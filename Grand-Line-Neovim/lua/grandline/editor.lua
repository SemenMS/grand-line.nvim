local M = {}
local api = vim.api
local rail = {}
local git = api.nvim_create_namespace("grand-line-git")
local revisions = {}

local function regular(buf)
  return vim.bo[buf].buftype == "" and vim.bo[buf].filetype ~= "netrw"
end

local function decorations(win)
  local buf = api.nvim_win_get_buf(win)
  local ft = vim.bo[buf].filetype
  local wo = vim.wo[win][0]
  if ft == "netrw" or ft == "NvimTree" then
    wo.winbar = "%#GrandMeta#  THOUSAND SUNNY %*"
  elseif vim.bo[buf].buftype == "terminal" and wo.winbar == "" then
    wo.winbar = "%#GrandMeta#  ENGINE ROOM %*"
  elseif regular(buf) then
    wo.statuscolumn = "%s%l %{%v:lua.GrandLineRail()%}"
    if ft ~= "markdown" and ft ~= "text" then
      local shift = vim.bo[buf].shiftwidth
      if shift == 0 then shift = vim.bo[buf].tabstop end
      if shift >= 2 then
        wo.listchars = "tab:│ ,leadmultispace:│" .. (" "):rep(shift - 1) .. ",extends:›,precedes:‹"
        wo.list = true
      end
    end
  end
end

local function scroll()
  for _, win in ipairs(api.nvim_tabpage_list_wins(0)) do
    local h = api.nvim_win_get_height(win)
    local n = api.nvim_buf_line_count(api.nvim_win_get_buf(win))
    local top = vim.fn.line("w0", win)
    local size = math.max(1, math.floor(h * h / n))
    local start = math.floor((top - 1) * (h - size) / math.max(n - h, 1))
    rail[win] = n > h and { top = top, first = start, last = start + size - 1 } or nil
  end
end

function _G.GrandLineRail()
  local state = rail[tonumber(vim.g.statusline_winid) or api.nvim_get_current_win()]
  if not state or vim.v.virtnum ~= 0 then return " " end
  local i = vim.v.lnum - state.top
  if i >= state.first and i <= state.last then return "%#GrandRail#▏%*" end
  return "%#GrandRailTrack#┆%*"
end

local function git_signs(buf)
  if not api.nvim_buf_is_valid(buf) or not regular(buf) or vim.bo[buf].binary
    or vim.fn.executable("git") == 0 then return end
  local path = api.nvim_buf_get_name(buf)
  local root = vim.fs.root(path, ".git")
  if not root or not vim.startswith(path, root .. "/") or api.nvim_buf_line_count(buf) > 16000 then return end
  local relative = path:sub(#root + 2)
  local version = api.nvim_buf_get_changedtick(buf)
  if revisions[buf] == version then return end
  revisions[buf] = version
  vim.system({ "git", "show", "HEAD:" .. relative }, { cwd = root, timeout = 1800 }, vim.schedule_wrap(function(result)
    if not api.nvim_buf_is_valid(buf) or api.nvim_buf_get_changedtick(buf) ~= version then return end
    api.nvim_buf_clear_namespace(buf, git, 0, -1)
    if result.code ~= 0 or #result.stdout > 2000000 or result.stdout:find("\0", 1, true) then return end
    local current = table.concat(api.nvim_buf_get_lines(buf, 0, -1, false), "\n")
    if vim.bo[buf].endofline then current = current .. "\n" end
    local diff = vim.text.diff(result.stdout, current, { result_type = "indices", algorithm = "histogram" }) or {}
    for _, hunk in ipairs(diff) do
      local _, removed, first, inserted = unpack(hunk)
      local hl = inserted == 0 and "Removed" or (removed == 0 and "Added" or "Changed")
      local char = inserted == 0 and "▁" or "┃"
      for i = math.max(1, first), math.max(1, first) + math.max(1, inserted) - 1 do
        if i <= api.nvim_buf_line_count(buf) then
          api.nvim_buf_set_extmark(buf, git, i - 1, 0, { sign_text = char, sign_hl_group = hl, priority = 5 })
        end
      end
    end
  end))
end

function M.terminal(args, title)
  vim.cmd("botright 12split")
  vim.cmd.enew()
  vim.bo.bufhidden = "wipe"
  vim.fn.jobstart(args or { vim.o.shell }, { term = true })
  vim.wo.winbar = "%#GrandSunnyTitle#  " .. require("grandline.icons").pick(" ", "") .. (title or "ENGINE ROOM") .. " %*"
  vim.wo.winhighlight = "Normal:GrandGallery,NormalNC:GrandGallery,EndOfBuffer:GrandGallery"
  vim.wo.number, vim.wo.relativenumber, vim.wo.signcolumn = false, false, "no"
  if not args then vim.cmd.startinsert() end
end

function M.git()
  local root = vim.fs.root(api.nvim_buf_get_name(0), ".git") or vim.fs.root(vim.fn.getcwd(), ".git")
  if not root or vim.fn.executable("git") ~= 1 then
    vim.notify("Captain's Log · No Git repository", vim.log.levels.WARN)
    return
  end
  M.terminal({ "git", "-C", root, "-c", "color.status=always", "status", "--short", "--branch" }, "CAPTAIN'S LOG · GIT")
end

function M.setup(group)
  api.nvim_create_autocmd({ "BufWinEnter", "FileType", "TermOpen" }, {
    group = group, callback = function()
      for _, win in ipairs(api.nvim_tabpage_list_wins(0)) do decorations(win) end
      scroll()
    end,
  })
  api.nvim_create_autocmd({ "WinScrolled", "WinResized", "TextChanged", "InsertLeave" }, { group = group, callback = scroll })
  api.nvim_create_autocmd("WinClosed", {
    group = group, callback = function(ev) rail[tonumber(ev.match)] = nil end,
  })
  api.nvim_create_autocmd({ "BufReadPost", "BufWritePost", "BufEnter", "FocusGained" }, {
    group = group, callback = function(ev)
      if ev.event == "FocusGained" or ev.event == "BufWritePost" then revisions[ev.buf] = nil end
      git_signs(ev.buf)
    end,
  })
  api.nvim_create_autocmd("BufWipeout", {
    group = group, callback = function(ev) revisions[ev.buf] = nil end,
  })
end

return M
