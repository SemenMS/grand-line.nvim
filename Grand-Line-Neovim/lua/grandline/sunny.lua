local M = {}
local api, uv = vim.api, vim.uv
local ui = require("grandline.surface")
local icons = require("grandline.icons")
local ns = api.nvim_create_namespace("grand-line-sunny")
local trees = {}
local statuses = {
  ["?"] = { "?", "GrandProject", 1 }, A = { "+", "Added", 2 }, M = { "~", "Changed", 3 },
  R = { "›", "GrandMeta", 4 }, D = { "−", "Removed", 5 }, U = { "!", "DiagnosticError", 6 },
}

local function editor(win)
  if not win or not api.nvim_win_is_valid(win) or api.nvim_win_get_config(win).relative ~= "" then return false end
  local buf = api.nvim_win_get_buf(win)
  return vim.bo[buf].buftype == "" and vim.bo[buf].filetype ~= "netrw"
end

local function directory(path)
  local s = path ~= "" and uv.fs_stat(path)
  if s and s.type == "directory" then return path end
  return path ~= "" and vim.fs.dirname(path) or vim.fn.getcwd()
end

local function root_for(path)
  local dir = directory(path)
  local cwd = vim.fn.getcwd()
  local project = require("grandline.logbook").root(dir)
  if project then return project end
  if cwd ~= vim.fn.expand("~") and cwd ~= "/" and vim.startswith(dir .. "/", cwd .. "/") then return cwd end
  return dir
end

local function read_dir(tree, path)
  if tree.cache[path] then return tree.cache[path] end
  local scan = uv.fs_scandir(path)
  local entries = {}
  if not scan then return entries end
  while true do
    local name, kind = uv.fs_scandir_next(scan)
    if not name then break end
    if name ~= ".git" then
      local full = vim.fs.joinpath(path, name)
      local info = kind == "link" and uv.fs_stat(full)
      entries[#entries + 1] = {
        label = name:gsub("[%c]", " "), path = full, parent = path,
        dir = kind == "directory" or (info and info.type == "directory") or false,
      }
    end
  end
  table.sort(entries, function(a, b)
    if a.dir ~= b.dir then return a.dir and not b.dir end
    return a.label:lower() < b.label:lower()
  end)
  tree.cache[path] = entries
  return entries
end

local function reveal(tree)
  if not tree.active or not vim.startswith(tree.active, tree.root .. "/") then return end
  local cursor = vim.fs.dirname(tree.active)
  while cursor and cursor ~= tree.root do
    tree.expanded[cursor] = true
    cursor = vim.fs.dirname(cursor)
  end
end

local function draw(tree, jump)
  if not api.nvim_win_is_valid(tree.win) then return end
  local width = api.nvim_win_get_width(tree.win)
  local old = api.nvim_win_get_cursor(tree.win)[1]
  local selected = tree.rows[old]
  local destination
  tree.rows = {}
  local lines = {
    { ui.text("  " .. ui.clip(vim.fs.basename(tree.root):upper(), width - 3), "GrandSunnyProject") },
    { ui.text("  " .. ("─"):rep(math.max(0, width - 4)), "GrandGoldRule") },
  }
  local function walk(path, depth)
    for _, item in ipairs(read_dir(tree, path)) do
      if #lines > 1200 then return end
      if tree.hidden or not item.label:match("^%.") or item.path == tree.active or tree.expanded[item.path] then
        local current = item.path == tree.active
        local expanded = tree.expanded[item.path]
        local indent = " " .. ("│ "):rep(math.min(depth, math.floor(width / 5)))
        local indicator = item.dir and (expanded and "⌄" or "›") or (current and "▎" or " ")
        local icon = item.dir and icons.pick(expanded and "" or "", "/") or icons.file(nil, item.path)
        local status = tree.git[item.path]
        local marker = status and " " .. status[1] .. " " or "   "
        local row = {
          ui.text(indent, "GrandTreeIndent"),
          ui.text(indicator .. " ", current and "GrandFlag" or "GrandMeta"),
          ui.text(icon .. " ", current and "GrandLogo" or (item.dir and "GrandMeta" or "GrandTreeIcon")),
        }
        local name_width = math.max(0, width - ui.total(row) - 3)
        row[#row + 1] = ui.text(ui.clip(item.label, name_width), current and "GrandTreeActiveText" or "GrandTreeText")
        row = ui.pad(row, width - 3)
        row[#row + 1] = ui.text(marker, status and status[2])
        local line = #lines + 1
        lines[line] = row
        tree.rows[line] = item
        if current and jump or selected and selected.path == item.path and not jump then destination = line end
        if item.dir and expanded then walk(item.path, depth + 1) end
      end
    end
  end
  walk(tree.root, 0)
  if #lines == 2 then lines[3] = { ui.text("  Empty directory", "GrandMuted") } end
  ui.write(tree.buf, ns, lines)
  for y, item in pairs(tree.rows) do
    if item.path == tree.active then
      api.nvim_buf_set_extmark(tree.buf, ns, y - 1, 0, {
        line_hl_group = "GrandTreeActive", priority = 1,
      })
    end
  end
  api.nvim_win_set_cursor(tree.win, { destination or math.max(1, math.min(#lines, math.max(3, old))), 0 })
end

local function git_status(tree)
  if vim.fn.executable("git") == 0 then return end
  local root = vim.fs.root(tree.root, ".git")
  if not root then tree.git = {}; return end
  tree.revision = (tree.revision or 0) + 1
  local rev = tree.revision
  vim.system({ "git", "--no-optional-locks", "-C", root, "status", "--porcelain=v1", "-z", "--untracked-files=normal" }, {
    timeout = 2500,
  }, vim.schedule_wrap(function(result)
    if not api.nvim_win_is_valid(tree.win) or rev ~= tree.revision or result.code ~= 0 then return end
    local skip, map = false, {}
    for entry in (result.stdout or ""):gmatch("[^%z]+") do
      if skip then
        skip = false
      else
        local xy = entry:sub(1, 2)
        skip = xy:find("[RC]") ~= nil
        local code = (xy:find("U", 1, true) or xy == "AA" or xy == "DD") and "U"
          or (xy:sub(2, 2) ~= " " and xy:sub(2, 2) or xy:sub(1, 1))
        local mark = statuses[code]
        local path = vim.fs.joinpath(root, (entry:sub(4):gsub("/$", "")))
        while mark and path ~= tree.root and vim.startswith(path, tree.root .. "/") do
          if not map[path] or map[path][3] < mark[3] then map[path] = mark end
          path = vim.fs.dirname(path)
        end
      end
    end
    tree.git = map
    draw(tree)
  end))
end

function M.window()
  for _, win in ipairs(api.nvim_tabpage_list_wins(0)) do
    if trees[api.nvim_win_get_buf(win)] then return win end
  end
end

function M.open(focus)
  local existing = M.window()
  if existing then
    if focus then api.nvim_set_current_win(existing) end
    return existing
  end
  local origin = api.nvim_get_current_win()
  local path = editor(origin) and api.nvim_buf_get_name(0) or ""
  local from_dashboard = vim.bo.filetype == "grandline"
  local root = root_for(path)
  local buf = api.nvim_create_buf(false, true)
  vim.bo[buf].bufhidden = "wipe"
  vim.bo[buf].filetype = "grandline-sunny"
  local win = api.nvim_open_win(buf, focus, { win = -1, split = "left", width = math.min(29, math.max(17, math.floor(vim.o.columns / 4))) })
  local tree = {
    buf = buf, win = win, origin = (editor(origin) or from_dashboard) and origin or nil, active = path, root = root,
    cache = {}, git = {}, rows = {}, expanded = {},
  }
  trees[buf] = tree
  local wo = vim.wo[win][0]
  wo.number, wo.relativenumber, wo.wrap, wo.list = false, false, false, false
  wo.signcolumn, wo.foldcolumn, wo.statuscolumn = "no", "0", ""
  wo.winbar = "%#GrandSunnyTitle#  THOUSAND SUNNY %*"
  wo.cursorline = true
  vim.wo[win].winfixwidth = true
  vim.wo[win].winhighlight = "Normal:GrandSunny,NormalNC:GrandSunny,EndOfBuffer:GrandSunny,CursorLine:GrandTreeHover"
  api.nvim_create_autocmd("BufWipeout", { buffer = buf, once = true, callback = function() trees[buf] = nil end })
  local function bind(key, fn, desc)
    vim.keymap.set("n", key, fn, { buffer = buf, nowait = true, desc = desc })
  end
  local function open(path_)
    if tree.origin and api.nvim_win_is_valid(tree.origin)
      and vim.bo[api.nvim_win_get_buf(tree.origin)].filetype == "grandline" then
      api.nvim_set_current_win(tree.origin)
      vim.cmd.edit({ args = { path_ } })
      return
    end
    if not editor(tree.origin) then
      for _, other in ipairs(api.nvim_tabpage_list_wins(0)) do
        if editor(other) then tree.origin = other; break end
      end
    end
    if not editor(tree.origin) then vim.cmd.vnew(); tree.origin = api.nvim_get_current_win() end
    api.nvim_set_current_win(tree.origin)
    vim.cmd.edit({ args = { path_ } })
  end
  local function activate()
    local item = tree.rows[api.nvim_win_get_cursor(win)[1]]
    if not item then return end
    if item.dir then
      tree.expanded[item.path] = not tree.expanded[item.path]
      draw(tree)
    else
      open(item.path)
    end
  end
  for _, key in ipairs({ "<CR>", "<2-LeftMouse>", "l", "o" }) do bind(key, activate, "Open or expand") end
  bind("h", function()
    local item = tree.rows[api.nvim_win_get_cursor(win)[1]]
    if not item then return end
    if item.dir and tree.expanded[item.path] then
      tree.expanded[item.path] = false
      draw(tree)
      return
    end
    for y, row in pairs(tree.rows) do
      if row.path == item.parent then api.nvim_win_set_cursor(win, { y, 0 }); break end
    end
  end, "Collapse or select parent")
  bind(".", function() tree.hidden = not tree.hidden; draw(tree) end, "Toggle hidden files")
  bind("r", function() tree.cache = {}; draw(tree); git_status(tree) end, "Refresh tree and Git")
  bind("a", function()
    local item = tree.rows[api.nvim_win_get_cursor(win)[1]]
    local parent = item and (item.dir and item.path or item.parent) or tree.root
    vim.ui.input({ prompt = "New file in " .. vim.fs.basename(parent) .. " > " }, function(name)
      if name and name ~= "" and api.nvim_win_is_valid(win) then open(vim.fs.joinpath(parent, name)) end
    end)
  end, "New file")
  bind("q", function() require("grandline.layout").toggle_sunny() end, "Hide Thousand Sunny")
  reveal(tree)
  draw(tree, true)
  git_status(tree)
  return win
end

function M.refresh(event)
  local win = M.window()
  if not win then return end
  local tree = trees[api.nvim_win_get_buf(win)]
  local current = api.nvim_get_current_win()
  local jump = false
  if editor(current) then
    local path = api.nvim_buf_get_name(0)
    if tree.active ~= path then
      tree.active = path
      if path ~= "" and not vim.startswith(path, tree.root .. "/") then
        tree.root, tree.cache, tree.expanded = root_for(path), {}, {}
        git_status(tree)
      end
      reveal(tree)
      jump = true
    end
    tree.origin = current
  end
  if event == "BufWritePost" or event == "FocusGained" or event == "DirChanged" then
    tree.cache = {}
    if event == "DirChanged" then
      tree.root, tree.expanded = root_for(tree.active or ""), {}
      reveal(tree)
    end
    git_status(tree)
  end
  draw(tree, jump)
end

return M
