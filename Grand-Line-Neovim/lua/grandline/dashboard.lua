local M = {}
local api = vim.api
local art = require("grandline.art")
local log = require("grandline.logbook")
local ns = api.nvim_create_namespace("grand-line-dashboard")
local selection_ns = api.nvim_create_namespace("grand-line-selection")
local pages = {}
local logo = {
  "┏━┓┏┓╻┏━╸   ┏━┓╻┏━╸┏━╸┏━╸",
  "┃ ┃┃┗┫┣╸    ┣━┛┃┣╸ ┃  ┣╸ ",
  "┗━┛╹ ╹┗━╸   ╹  ╹┗━╸┗━╸┗━╸",
}
local cover_logo = {
  " ███   █   █  █████      ████   ███  █████   ███  █████",
  "█   █  ██  █  █          █   █   █   █      █     █    ",
  "█   █  █ █ █  ████       ████    █   ████   █     ████ ",
  "█   █  █  ██  █          █       █   █      █     █    ",
  " ███   █   █  █████      █      ███  █████   ███  █████",
}
local phrases = {
  "Laugh Tale awaits beyond the last chart.",
  "Will of D. · Some names outlive every chart.",
  "Four Road Poneglyphs. One final island.",
  "Going Merry · A promise carried by the sea.",
  "Devil Fruits · Every power has its price.",
  "Bounty · A name the sea remembers.",
  "Gear 5 · Even the horizon can bend.",
  "Log Pose · There is always another island.",
}
local jolly = {
  [[          ___________          ]],
  [[      ___/___________\___      ]],
  [[     /       _____       \     ]],
  [[     '--.  /  o o  \  .--'     ]],
  [[      x  \|    ^    |/  x      ]],
  [[       \\  \_|||||_/  //       ]],
  [[         '//     \\'           ]],
}

local function picker()
  return require("grandline.picker")
end

local function explorer()
  require("grandline.layout").toggle_sunny()
end
M.explorer = explorer

local function recent()
  picker().open("Captain's Log · Recent files", log.recent(), picker().edit)
end

local function islands()
  picker().open("Islands · Recent projects", log.projects(), function(item) log.island(item.path) end)
end

local routes = {
  { "n", "Set Sail", "New file", "", function() vim.cmd.enew() end },
  { "f", "Treasure Hunt", "Find files", "", function() picker().files() end },
  { "g", "Poneglyph Search", "Live grep", "󰱼", function() picker().grep() end },
  { "r", "Captain's Log", "Recents", "", recent },
  { "p", "Grand Line", "Islands", "󰆋", islands },
  { "s", "Shipwright", "Settings", "", function()
    vim.cmd.edit({ args = { vim.fn.stdpath("config") .. "/init.lua" } })
  end },
  { "l", "Eternal Pose", "Restore", "󰆓", log.restore },
  { "q", "Drop Anchor", "Quit", "󰈆", function() vim.cmd.quit() end },
}
M.routes = routes

local surface = require("grandline.surface")
local text, clip, fill, total, pad = surface.text, surface.clip, surface.fill, surface.total, surface.pad
local icons = require("grandline.icons")

local function photo(item, width, height)
  local rows = art.render(item, width, height)
  if rows then return rows end
  local result = {}
  local top = math.max(0, math.floor((height - #jolly) / 2))
  for i = 1, height do
    local drawing = jolly[i - top] or ""
    if width < 32 or height < #jolly then
      drawing = i == math.ceil(height / 2) and (icons.pick("󰚌  JOLLY ROGER", "×  JOLLY ROGER  ×")) or ""
    end
    result[i] = pad({ text(clip(drawing, width), "GrandLogo") }, width, "GrandImage", true)
  end
  return result
end

local function select_row(state, win)
  api.nvim_buf_clear_namespace(state.buf, selection_ns, 0, -1)
  local y = api.nvim_win_get_cursor(win)[1]
  local row = state.clicks[y]
  if row and row.margin > 0 then
    api.nvim_buf_set_extmark(state.buf, selection_ns, y - 1, row.margin - 1, {
      virt_text = { { "›", "GrandFlag" } }, virt_text_pos = "overlay", hl_mode = "combine",
    })
  end
end

local function paint(state, win, lines)
  local height, width = api.nvim_win_get_height(win), api.nvim_win_get_width(win)
  local old_line = api.nvim_win_get_cursor(win)[1]
  local previous = state.clicks and state.clicks[old_line]
  local offset = math.max(0, math.floor((height - #lines) / 2))
  local contents, highlights, clicks = {}, {}, {}
  for _ = 1, offset do contents[#contents + 1] = "" end
  local destination
  for _, row in ipairs(lines) do
    local parts = row.parts
    local col = math.max(0, math.floor((width - total(parts)) / 2))
    row.margin = col
    local chunks = { (" "):rep(col) }
    for _, piece in ipairs(parts) do
      if #piece[1] > 0 then
        local next_col = col + #piece[1]
        highlights[#highlights + 1] = { #contents, col, next_col, piece[2] }
        chunks[#chunks + 1], col = piece[1], next_col
      end
    end
    contents[#contents + 1] = table.concat(chunks)
    if row.action then
      clicks[#contents] = row
      if not destination or (previous and previous.key == row.key) then destination = #contents end
    end
  end
  state.clicks = clicks
  local buf = state.buf
  vim.bo[buf].modifiable = true
  api.nvim_buf_clear_namespace(buf, ns, 0, -1)
  api.nvim_buf_set_lines(buf, 0, -1, false, contents)
  for _, hl in ipairs(highlights) do
    if hl[4] then api.nvim_buf_set_extmark(buf, ns, hl[1], hl[2], { end_col = hl[3], hl_group = hl[4] }) end
  end
  vim.bo[buf].modifiable = false
  api.nvim_win_set_cursor(win, { destination or 1, 0 })
  select_row(state, win)
  if #contents <= height then vim.api.nvim_win_call(win, function() vim.fn.winrestview({ topline = 1 }) end) end
end

local function stats()
  local manager = package.loaded.lazy
  if manager then
    local info = manager.stats()
    if info.startuptime > 0 then return ("%.1f ms  ·  %d/%d plugins"):format(info.startuptime, info.loaded, info.count) end
    return ("%d/%d plugins"):format(info.loaded, info.count)
  end
  return "Neovim"
end

local function render(state, win)
  local height = api.nvim_win_get_height(win)
  local cols = api.nvim_win_get_width(win)
  local width = math.min(110, math.max(10, cols - 4))
  local wide = width >= 73 and height >= 19
  local lines = {}
  local function line(parts, action, key)
    lines[#lines + 1] = { parts = parts, action = action, key = key }
  end
  local function label(value, group)
    line({ text(clip(value, width), group) })
  end
  local item = state.item

  label("GRAND LINE   " .. icons.pick("", "◇") .. "   NEOVIM EDITION", "GrandMeta")
  if width >= 80 and height >= 31 then
    for _, row in ipairs(cover_logo) do label(row, "GrandLogo") end
  elseif width >= 33 and height >= 19 then
    for _, row in ipairs(logo) do label(row, "GrandLogo") end
  else
    label("ONE PIECE", "GrandLogo")
  end
  if height >= 17 then label(state.phrase, "GrandMuted") end
  if height >= 14 then line({ text(("━"):rep(width), "GrandGoldRule") }) end

  local left = wide and (width >= 91 and 42 or 33) or width
  local right = width - left - 3
  local image_height = wide and math.min(18, math.max(7, height - #lines - 5))
    or math.min(10, math.max(0, height - 16))
  local image_width = wide and right - 2 or math.min(width, 52)
  local display_width, display_height
  if item then
    display_width, display_height = art.fit(item, image_width, math.max(1, image_height))
  else
    display_width, display_height = math.min(image_width, 29), math.min(image_height, 7)
  end
  if not wide and image_height == 0 then display_height = 0 end
  local image_rows = display_height > 0 and photo(item, display_width, display_height) or {}
  if wide and #image_rows > 0 then
    for i, row in ipairs(image_rows) do
      local framed = { text("│", "GrandGoldRule") }
      vim.list_extend(framed, row)
      framed[#framed + 1] = text("│", "GrandGoldRule")
      image_rows[i] = pad(framed, right, nil, true)
    end
    table.insert(image_rows, 1, pad({ text("╭" .. ("─"):rep(display_width) .. "╮", "GrandGoldRule") }, right, nil, true))
    image_rows[#image_rows + 1] = pad({ text("╰" .. ("─"):rep(display_width) .. "╯", "GrandGoldRule") }, right, nil, true)
  end
  local function menu(route)
    local prefix = " " .. route[1] .. " "
    local icon = icons.pick("  " .. route[4], "")
    local action = text(clip(icon .. "  " .. route[2], math.max(1, left - #prefix)), "GrandAction")
    local details = wide and width >= 91 and text(clip(route[3], math.max(0, left - #prefix - action[3] - 2)), "GrandMuted")
    if details then
      return { text(prefix, "GrandKey"), action, fill(left - #prefix - action[3] - details[3] - 1), details, fill(1) }
    end
    return pad({ text(prefix, "GrandKey"), action }, left)
  end

  if wide then
    local function columns(a, b)
      return vim.list_extend(pad(a, left + 3), pad(b, right))
    end
    line(columns({ text("NAVIGATION", "GrandMeta") },
      pad({ text(clip(item and item.title or "Jolly Roger", right), "GrandMeta") }, right, nil, true)))
    local index = {}
    local function add(parts, action, key)
      index[#index + 1] = { parts = parts, action = action, key = key }
    end
    for _, route in ipairs(routes) do add(menu(route), route[5], route[1]) end
    local space = height - #lines - #routes - 2
    if space >= 3 then
      add({ text(("─"):rep(left), "GrandGoldRule") })
      add({ text("CAPTAIN'S LOG", "GrandMeta") })
      local files = state.files
      if #files == 0 then add({ text("  No recent files", "GrandMuted") }) end
      for i = 1, math.min(3, #files, space - 2) do
        local file = files[i]
        add({ text(" " .. i .. " ", "GrandKey"), text(clip("  " .. file.label, left - 3), "GrandAction") },
          function() picker().edit(file) end, tostring(i))
      end
    end
    if height - #lines - #index >= 5 then
      add({ text(("─"):rep(left), "GrandGoldRule") })
      add({ text("ISLANDS", "GrandMeta") })
      if #state.projects == 0 then add({ text("  No recent projects", "GrandMuted") }) end
      for i = 1, math.min(3, #state.projects, height - #lines - #index - 2) do
        local item_ = state.projects[i]
        add({ text(" " .. (i + 3) .. " ", "GrandKey"), text(clip("  " .. item_.label, left - 3), "GrandProject") },
          function() log.island(item_.path) end, tostring(i + 3))
      end
    end
    for i = 1, math.max(#index, #image_rows) do
      local entry = index[i] or {}
      line(columns(entry.parts or {}, image_rows[i] or {}), entry.action, entry.key)
    end
  else
    for _, row in ipairs(image_rows) do line(pad(row, width, nil, true)) end
    for _, route in ipairs(routes) do
      line(menu(route), route[5], route[1])
    end
  end
  if height >= #lines + 2 then line({ text(("─"):rep(width), "GrandGoldRule") }) end
  local extra = width >= 62 and "     [a] New panel   [?] Keys" or ""
  label(stats() .. extra, "GrandMuted")
  paint(state, win, lines)
end

local function show(win)
  local buf = api.nvim_create_buf(false, true)
  local state = {
    buf = buf, item = art.choose(),
    phrase = phrases[math.random(#phrases)],
  }
  state.files, state.projects = log.recent(3), log.projects(3)
  pages[buf] = state
  vim.bo[buf].bufhidden = "wipe"
  vim.bo[buf].filetype = "grandline"
  api.nvim_win_set_buf(win, buf)
  local wo = vim.wo[win][0]
  wo.number, wo.relativenumber, wo.signcolumn, wo.foldcolumn = false, false, "no", "0"
  wo.cursorline, wo.wrap, wo.list = false, false, false
  wo.statuscolumn, wo.winbar = "", ""
  api.nvim_create_autocmd("BufWipeout", {
    buffer = buf, once = true, callback = function()
      pages[buf] = nil
    end,
  })
  local function map(key, action, desc)
    vim.keymap.set("n", key, action, { buffer = buf, desc = desc, nowait = true })
  end
  api.nvim_create_autocmd("CursorMoved", {
    buffer = buf, callback = function()
      if api.nvim_get_current_win() == win then select_row(state, win) end
    end,
  })
  for _, route in ipairs(routes) do map(route[1], route[5], route[2]) end
  map("e", explorer, "Thousand Sunny")
  map("?", function() vim.cmd.GrandLineKeys() end, "Show keybindings")
  map("a", function()
    state.item = art.choose(true)
    render(state, win)
  end, "Choose another manga panel")
  map("<CR>", function()
    local entry = state.clicks[api.nvim_win_get_cursor(0)[1]]
    if entry then entry.action() end
  end, "Open selected route")
  local function move(step)
    local y = api.nvim_win_get_cursor(0)[1] + step
    while y > 0 and y <= api.nvim_buf_line_count(buf) do
      if state.clicks[y] then
        api.nvim_win_set_cursor(0, { y, 0 })
        break
      end
      y = y + step
    end
  end
  for _, key in ipairs({ "j", "<Down>" }) do map(key, function() move(1) end, "Next route") end
  for _, key in ipairs({ "k", "<Up>" }) do map(key, function() move(-1) end, "Previous route") end
  for i = 1, 3 do
    map(tostring(i), function()
      local entry = state.files[i]
      if entry then picker().edit(entry) end
    end, "Open recent file " .. i)
    map(tostring(i + 3), function()
      local entry = state.projects[i]
      if entry then log.island(entry.path) end
    end, "Open recent island " .. i)
  end
  render(state, win)
end

function M.open(reuse)
  if vim.bo.filetype == "grandline" then return end
  if not reuse then vim.cmd.tabnew() end
  show(api.nvim_get_current_win())
end

function M.manga()
  require("grandline.layout").toggle_wanted()
end

function M.refresh()
  for _, win in ipairs(api.nvim_tabpage_list_wins(0)) do
    local state = pages[api.nvim_win_get_buf(win)]
    if state then render(state, win) end
  end
end

function M.setup(group)
  api.nvim_create_autocmd("VimEnter", {
    group = group, once = true,
    callback = function()
      vim.schedule(function()
        if #api.nvim_list_uis() == 0 or vim.fn.argc() > 0 or vim.v.this_session ~= "" or vim.v.exiting ~= vim.NIL then return end
        if vim.bo.buftype == "" and vim.bo.filetype == "" and not vim.bo.modified
          and api.nvim_buf_get_name(0) == "" and api.nvim_buf_line_count(0) == 1 and api.nvim_get_current_line() == "" then
          M.open(true)
        end
      end)
    end,
  })
  api.nvim_create_autocmd({ "ColorScheme", "WinResized", "TabEnter", "VimResume" }, { group = group, callback = M.refresh })
  api.nvim_create_autocmd("User", {
    group = group, pattern = { "GrandLineArt", "LazyVimStarted" }, callback = M.refresh,
  })
  api.nvim_create_autocmd({ "VimLeavePre", "VimSuspend" }, { group = group, callback = art.release })
end

return M
