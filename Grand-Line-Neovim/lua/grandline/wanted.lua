local M = {}
local api = vim.api
local art = require("grandline.art")
local surface = require("grandline.surface")
local ns = api.nvim_create_namespace("grand-line-wanted")
local cards = {}

local masthead = {
  "╻ ╻┏━┓┏┓╻╺┳╸┏━╸╺┳┓",
  "┃╻┃┣━┫┃┗┫ ┃ ┣╸  ┃┃",
  "┗┻┛╹ ╹╹ ╹ ╹ ┗━╸╺┻┛",
}

local function render(state)
  local win = state.win
  if not api.nvim_win_is_valid(win) then return end
  local width, height = api.nvim_win_get_width(win), api.nvim_win_get_height(win)
  local span = math.max(1, width - 4)
  local item = state.items[state.index]
  local character = item and item.character
  local gallery = state.gallery
  local lines = {}
  local function line(value, hl)
    local text = surface.text(surface.clip(value, span), hl)
    lines[#lines + 1] = surface.pad({ text }, width, nil, true)
  end
  local gold = ("─"):rep(math.max(0, math.floor((math.min(span, 31) - 5) / 2)))
  local ornament = require("grandline.icons").pick("󰚌", "◇")
  local rule = "◆" .. gold .. " " .. ornament .. " " .. gold .. "◆"
  local compact = height < 22 or span < 23
  if not compact then line(rule, "GrandGoldRule") end
  if compact then
    line(gallery and "MANGA ARCHIVE" or "WANTED", "GrandPosterTitle")
  else
    for _, row in ipairs(masthead) do line(row, "GrandPosterTitle") end
  end
  local caption = compact and "DEAD OR ALIVE" or "D E A D  O R  A L I V E"
  line(character and caption or (gallery and "MANGA ARCHIVE" or "MANGA COLLECTION"), "GrandFlag")
  if not compact then
    line(rule, "GrandGoldRule")
    line("", "GrandMuted")
  end

  -- Fit the card to the artwork; Kitty only needs to letterbox the last terminal cell.
  local footer = (item and 3 or 1) + (character and item.bounty and 1 or 0) + (not compact and 3 or 0)
  local room = math.max(1, height - #lines - footer)
  local framed = room >= 8 and span >= 9
  local image_width, image_height = art.fit(item, math.max(1, span - 2), room - (framed and 2 or 0))
  local photo = item and room >= 4 and art.render(item, image_width, image_height)
  if photo then
    local horizontal = math.max(1, image_width)
    local function edge(left, right) line(left .. ("─"):rep(horizontal) .. right, "GrandGoldRule") end
    if framed then edge("╭", "╮") end
    for _, pixels in ipairs(photo) do
      local parts = { surface.text("│", "GrandGoldRule") }
      vim.list_extend(parts, pixels)
      parts[#parts + 1] = surface.text("│", "GrandGoldRule")
      lines[#lines + 1] = surface.pad(parts, width, nil, true)
    end
    if framed then edge("╰", "╯") end
  elseif room >= 2 then
    line("◇  JOLLY ROGER  ◇", "GrandLogo")
  end

  if item then
    if not compact then line("", "GrandMuted") end
    line(character and character:upper() or item.title, "GrandPosterName")
    if item.bounty and character then
      line(item.bounty .. "  BERRIES", "GrandLogo")
    end
    line(item.crew or (gallery and "Manga Archive") or "", "GrandMuted")
    if not compact then line(rule, "GrandGoldRule") end
    if #state.items > 1 then
      line(("%02d / %02d   ← →  ·  q close"):format(state.index, #state.items), "GrandMuted")
    end
  else
    line("No local illustrations", "GrandMuted")
  end

  for _ = 1, math.max(0, math.floor((height - #lines) / 2)) do table.insert(lines, 1, {}) end
  surface.write(state.buf, ns, lines)
  api.nvim_win_set_cursor(win, { 1, 0 })
  api.nvim_win_call(win, function() vim.fn.winrestview({ topline = 1 }) end)
end

function M.window()
  for _, win in ipairs(api.nvim_tabpage_list_wins(0)) do
    if cards[api.nvim_win_get_buf(win)] then return win end
  end
end

function M.width(gallery)
  local cols = vim.o.columns
  return gallery and math.min(72, math.floor(cols * 0.53)) or math.min(35, math.floor(cols * 0.265))
end

function M.open(gallery, close)
  local old = M.window()
  if old and cards[api.nvim_win_get_buf(old)].gallery == gallery then return old end
  if old then api.nvim_win_close(old, false) end
  local buf = api.nvim_create_buf(false, true)
  vim.bo[buf].bufhidden = "wipe"
  vim.bo[buf].filetype = "grandline-manga"
  local options = { win = -1, split = "right", width = M.width(gallery) }
  local floating = vim.o.columns < (gallery and 87 or 65)
  if floating then
    local width = math.max(12, math.min(58, vim.o.columns - 6))
    options = {
      relative = "editor", row = 1, col = math.floor((vim.o.columns - width - 2) / 2),
      width = width, height = math.max(4, vim.o.lines - 5), border = "rounded", style = "minimal",
    }
  end
  local win = api.nvim_open_win(buf, gallery or floating, options)
  local items = art.catalog()
  local previous = vim.t.grandline_poster
  local index = 1
  for i, item in ipairs(items) do if item.title == previous then index = i; break end end
  local tab = api.nvim_get_current_tabpage()
  local state = { buf = buf, win = win, gallery = gallery, items = items, index = index, tab = tab }
  cards[buf] = state
  local wo = vim.wo[win][0]
  wo.number, wo.relativenumber, wo.signcolumn, wo.foldcolumn = false, false, "no", "0"
  wo.list, wo.wrap, wo.cursorline, wo.cursorcolumn = false, false, false, false
  wo.statuscolumn, wo.winbar = "", ""
  vim.wo[win].winfixwidth = not floating
  vim.wo[win].winhighlight = "Normal:GrandGallery,NormalNC:GrandGallery,NormalFloat:GrandGallery,EndOfBuffer:GrandGallery,FloatBorder:GrandGoldRule"
  api.nvim_create_autocmd("BufWipeout", {
    once = true, buffer = buf, callback = function() cards[buf] = nil end,
  })
  local function bind(key, fn, desc)
    vim.keymap.set("n", key, fn, { buffer = buf, nowait = true, desc = desc })
  end
  bind("q", close, "Close WANTED")
  bind("<Esc>", close, "Close WANTED")
  for _, key in ipairs({ "l", "<Right>", "]i" }) do bind(key, function() M.step(1) end, "Next illustration") end
  for _, key in ipairs({ "h", "<Left>", "[i" }) do bind(key, function() M.step(-1) end, "Previous illustration") end
  bind("]", function() M.step(1, true) end, "Next character")
  bind("[", function() M.step(-1, true) end, "Previous character")
  render(state)
  return win
end

function M.step(delta, character)
  local win = M.window()
  if not win then return end
  local state = cards[api.nvim_win_get_buf(win)]
  local n = #state.items
  if n < 2 then return end
  local start = state.index
  local cur = state.items[start].character
  for dist = 1, n - 1 do
    local i = (start - 1 + dist * delta) % n + 1
    local item = state.items[i]
    if not character or (item.character and item.character ~= cur) then
      state.index = i
      vim.t[state.tab].grandline_poster = item.title
      render(state)
      return
    end
  end
  if character then require("grandline.notice").show("WANTED", "One identified character in this collection") end
end

function M.refresh()
  local win = M.window()
  if win then render(cards[api.nvim_win_get_buf(win)]) end
end

return M
