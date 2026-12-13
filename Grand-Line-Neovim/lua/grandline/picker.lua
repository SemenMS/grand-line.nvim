local M = {}
local api = vim.api
local ui = require("grandline.surface")
local active

function M.open(title, entries, accept, search, preview)
  if active and api.nvim_win_is_valid(active) then api.nvim_win_close(active, true) end
  local width = math.min(preview and 112 or 83, vim.o.columns - 6)
  local height = math.min(19, vim.o.lines - 7)
  local split = preview and width >= 85
  local list_width = split and math.floor(width * 0.53) or width
  if width < 18 or height < 4 then
    if not search then vim.ui.select(entries, { prompt = title, format_item = function(x) return x.label end }, function(x)
      if x then accept(x) end
    end) end
    return
  end

  local prompt = api.nvim_create_buf(false, true)
  local results = api.nvim_create_buf(false, true)
  vim.bo[prompt].bufhidden = "wipe"
  vim.bo[results].bufhidden = "wipe"
  vim.bo[prompt].filetype = "grandline-picker"
  local row = math.max(1, math.floor((vim.o.lines - height - 4) / 2))
  local col = math.floor((vim.o.columns - width - 2) / 2)
  local panel = api.nvim_open_win(results, false, {
    relative = "editor", row = row + 3, col = col, width = list_width, height = height,
    border = "rounded", style = "minimal", focusable = false,
    title = { { "  RESULTS  ", "GrandPickerTitle" } },
    footer = " ↑↓ Navigate · Enter Open · Esc Close ", footer_pos = "center",
  })
  local preview_buf, preview_win
  if split then
    preview_buf = api.nvim_create_buf(false, true)
    vim.bo[preview_buf].bufhidden = "wipe"
    preview_win = api.nvim_open_win(preview_buf, false, {
      relative = "editor", row = row + 3, col = col + list_width + 2, width = width - list_width - 2,
      height = height, border = "rounded", style = "minimal", focusable = false,
      title = { { "  PREVIEW  ", "GrandPickerTitle" } },
    })
    vim.wo[preview_win].wrap = false
    vim.wo[preview_win].cursorline = true
    vim.wo[preview_win].winhighlight = "NormalFloat:GrandGallery,FloatBorder:FloatBorder,CursorLine:GrandTreeHover"
  end
  local win = api.nvim_open_win(prompt, true, {
    relative = "editor", row = row, col = col, width = width, height = 1,
    border = "rounded", style = "minimal", title = { { "  " .. title .. "  ", "GrandPickerTitle" } }, title_pos = "left",
  })
  active = win
  vim.wo[panel].cursorline = true
  vim.wo[panel].winhighlight = "CursorLine:PmenuSel"
  local matches, selection, offset, generation = {}, 1, 0, 0
  local pending
  local last_preview
  local function draw_preview()
    if not preview_win or not api.nvim_win_is_valid(preview_win) then return end
    local item = matches[selection]
    if item == last_preview then return end
    last_preview = item
    local lines, selected_line = { "  Select a result" }, 1
    local filetype = ""
    if item and item.path then
      local stat = vim.uv.fs_stat(item.path)
      local f = stat and stat.type == "file" and io.open(item.path, "rb")
      local bytes = f and f:read(96 * 1024)
      if f then f:close() end
      if bytes and not bytes:find("\0", 1, true) then
        local first = math.max(1, (item.line or 1) - math.floor(height / 3))
        lines = {}
        local number = 0
        for line in (bytes .. "\n"):gmatch("([^\n]*)\n") do
          number = number + 1
          if number >= first then lines[#lines + 1] = line:gsub("\r$", "") end
          if #lines >= height then break end
        end
        if #lines == 0 then lines = { "  Preview unavailable at this line" } end
        selected_line = math.max(1, math.min(#lines, (item.line or 1) - first + 1))
        filetype = vim.filetype.match({ filename = item.path }) or ""
      else
        lines = { bytes and "  Binary file" or "  Preview unavailable" }
      end
    end
    vim.treesitter.stop(preview_buf)
    api.nvim_buf_set_lines(preview_buf, 0, -1, false, lines)
    vim.bo[preview_buf].syntax = filetype
    if filetype ~= "" then pcall(vim.treesitter.start, preview_buf, vim.treesitter.language.get_lang(filetype)) end
    api.nvim_win_set_cursor(preview_win, { selected_line, 0 })
  end
  local function draw(message)
    if not api.nvim_win_is_valid(panel) then return end
    if selection <= offset then offset = selection - 1 end
    if selection > offset + height then offset = selection - height end
    local lines = {}
    for i = offset + 1, math.min(offset + height, #matches) do
      lines[#lines + 1] = "  " .. ui.clip(matches[i].label:gsub("[%c]", " "), list_width - 3)
    end
    if #lines == 0 then lines[1] = "  " .. (message or "No matches") end
    api.nvim_buf_set_lines(results, 0, -1, false, lines)
    api.nvim_win_set_cursor(panel, { math.min(#lines, selection - offset), 0 })
    draw_preview()
  end
  local function update()
    generation = generation + 1
    local current = generation
    local query = api.nvim_buf_get_lines(prompt, 0, 1, false)[1] or ""
    selection, offset = 1, 0
    if not search then
      matches = query == "" and entries or vim.fn.matchfuzzy(entries, query, { key = "label" })
      return draw()
    end
    if pending and not pending:is_closing() then pending:kill(15) end
    matches = {}
    draw(query == "" and "Type a literal phrase to search the current project" or "Searching…")
    if query == "" then return end
    vim.defer_fn(function()
      if current ~= generation or not api.nvim_win_is_valid(win) then return end
      pending = search(query, function(items, message)
        if current ~= generation or not api.nvim_win_is_valid(win) then return end
        matches = items
        draw(message)
      end)
    end, 150)
  end

  api.nvim_create_autocmd({ "TextChangedI", "TextChangedP", "TextChanged" }, { buffer = prompt, callback = update })
  api.nvim_create_autocmd("WinClosed", {
    pattern = tostring(win), once = true,
    callback = function()
      if pending and not pending:is_closing() then pending:kill(15) end
      if api.nvim_win_is_valid(panel) then api.nvim_win_close(panel, true) end
      if preview_win and api.nvim_win_is_valid(preview_win) then api.nvim_win_close(preview_win, true) end
      if active == win then active = nil end
    end,
  })
  local function close()
    vim.cmd.stopinsert()
    if api.nvim_win_is_valid(win) then api.nvim_win_close(win, true) end
  end
  local function move(amount)
    selection = math.max(1, math.min(#matches, selection + amount))
    draw()
  end
  local function bind(key, fn)
    vim.keymap.set({ "n", "i" }, key, fn, { buffer = prompt, nowait = true })
  end
  bind("<Esc>", close)
  bind("<C-c>", close)
  bind("<Down>", function() move(1) end)
  bind("<Up>", function() move(-1) end)
  bind("<C-n>", function() move(1) end)
  bind("<C-p>", function() move(-1) end)
  bind("<CR>", function()
    local item = matches[selection]
    if not item then return end
    close()
    accept(item)
  end)
  update()
  vim.cmd.startinsert()
end

function M.edit(item)
  vim.cmd.edit({ args = { item.path } })
  if item.line then api.nvim_win_set_cursor(0, { item.line, (item.column or 1) - 1 }) end
end

local function telescope()
  if #api.nvim_get_runtime_file("lua/telescope/builtin/init.lua", false) == 0 then return end
  local ok, builtin = pcall(require, "telescope.builtin")
  if ok then return builtin end
end

function M.files(directory)
  directory = directory or vim.fn.getcwd()
  local builtin = telescope()
  if builtin then return builtin.find_files({ cwd = directory, prompt_title = "Treasure Hunt" }) end
  if vim.fn.executable("rg") ~= 1 then
    return vim.cmd.Explore({ args = { directory } })
  end
  local origin = api.nvim_get_current_win()
  local buffer = api.nvim_get_current_buf()
  vim.system({ "rg", "--files", "--hidden", "--color=never", "-g", "!.git", "-0" }, {
    cwd = directory, timeout = 4000,
  }, vim.schedule_wrap(function(result)
    if not api.nvim_win_is_valid(origin) or api.nvim_get_current_win() ~= origin
      or api.nvim_get_current_buf() ~= buffer then return end
    local entries = {}
    for file in (result.stdout or ""):gmatch("[^%z]+") do
      entries[#entries + 1] = { label = file, path = vim.fs.joinpath(directory, file) }
      if #entries >= 15000 then break end
    end
    M.open("Treasure Hunt · Files", entries, M.edit, nil, true)
  end))
end

function M.grep()
  local builtin = telescope()
  if builtin then
    return builtin.live_grep({ prompt_title = "Poneglyph Search", additional_args = { "--fixed-strings" } })
  end
  if vim.fn.executable("rg") ~= 1 then
    vim.notify("Poneglyph Search · ripgrep is unavailable", vim.log.levels.WARN)
    return
  end
  local cwd = vim.fn.getcwd()
  M.open("Poneglyph Search · Contents", {}, M.edit, function(query, result)
    return vim.system({ "rg", "--json", "--smart-case", "--fixed-strings", "--max-count", "40", "--", query }, {
      cwd = cwd, timeout = 3500,
    }, vim.schedule_wrap(function(response)
      local entries = {}
      for line in (response.stdout or ""):gmatch("[^\n]+") do
        local ok, event = pcall(vim.json.decode, line)
        if ok and event.type == "match" then
          local d = event.data
          local path = d.path.text or vim.base64.decode(d.path.bytes)
          local excerpt = (d.lines.text or ""):gsub("^%s+", ""):gsub("%s+$", "")
          entries[#entries + 1] = {
            label = ("%s:%d  %s"):format(path, d.line_number, excerpt),
            path = vim.fs.joinpath(cwd, path), line = d.line_number, column = d.submatches[1].start + 1,
          }
          if #entries >= 500 then break end
        end
      end
      local msg = (response.code ~= 0 and response.code ~= 1) and "Search interrupted" or nil
      result(entries, msg)
    end))
  end, true)
end

return M
