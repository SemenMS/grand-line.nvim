local M = {}
local api = vim.api
local surface = require("grandline.surface")
local icons = require("grandline.icons")

local function regular(buf)
  return api.nvim_buf_is_valid(buf) and vim.bo[buf].buftype == "" and vim.bo[buf].buflisted
    and vim.bo[buf].filetype ~= "netrw"
end

local function buffers()
  return vim.tbl_filter(regular, api.nvim_list_bufs())
end

local function escape(value)
  return value:gsub("[%c]", " "):gsub("%%", "%%%%")
end

function _G.GrandLineTabMouse(buf, _, button)
  if button == "l" and regular(buf) then
    if regular(api.nvim_get_current_buf()) then return api.nvim_set_current_buf(buf) end
    for _, win in ipairs(api.nvim_tabpage_list_wins(0)) do
      if regular(api.nvim_win_get_buf(win)) then
        api.nvim_set_current_win(win)
        return api.nvim_set_current_buf(buf)
      end
    end
  end
end

function _G.GrandLineTabClose(buf, _, button)
  if button ~= "l" or not regular(buf) then return end
  if vim.bo[buf].modified then
    vim.notify("Log Pose · Save this buffer before closing", vim.log.levels.WARN)
    return
  end
  local replacement
  for _, other in ipairs(buffers()) do
    if other ~= buf then replacement = other; break end
  end
  local ok, err = pcall(function()
    for _, win in ipairs(api.nvim_list_wins()) do
      if api.nvim_win_get_buf(win) == buf then
        if not replacement then replacement = api.nvim_create_buf(true, false) end
        api.nvim_win_set_buf(win, replacement)
      end
    end
    vim.cmd.bdelete({ count = buf })
  end)
  if not ok then vim.notify(err, vim.log.levels.WARN) end
end

function _G.GrandLineTabline()
  local cols = vim.o.columns
  local current = api.nvim_get_current_buf()
  if not regular(current) then
    local fallback = vim.fn.bufnr("#")
    current = regular(fallback) and fallback or current
  end
  local title = cols >= 72 and (" " .. icons.pick("", "◇") .. "  GRAND LINE  ") or " ◇ "
  local count = vim.fn.tabpagenr("$")
  local tail = count > 1 and ("  %d/%d  "):format(vim.fn.tabpagenr(), count) or ""
  local avail = cols - vim.fn.strdisplaywidth(title) - #tail - 1
  local parts = { "%#GrandTabBrand#", title, "%#TabLineFill#" }
  local entries, at = {}, nil
  for _, buf in ipairs(buffers()) do
    local name = vim.fs.basename(api.nvim_buf_get_name(buf))
    if not name or name == "" then name = "[New]" end
    name = surface.clip(name, cols >= 105 and 26 or 17)
    local ft = vim.bo[buf].filetype
    local icon = icons.file(ft, api.nvim_buf_get_name(buf))
    local dirty = vim.bo[buf].modified and " ●" or ""
    local label = " " .. icon .. "  " .. name
    local width = vim.fn.strdisplaywidth(label .. dirty .. " × │")
    entries[#entries + 1] = { buf = buf, label = label, dirty = dirty, width = width }
    if buf == current then at = #entries end
  end
  local first, left = 1, 0
  if at then
    for i = 1, at do left = left + entries[i].width end
    while left > avail and first < at do
      left, first = left - entries[first].width, first + 1
    end
  end
  for i = first, #entries do
    local e = entries[i]
    if e.width > avail then break end
    local selected = e.buf == current
    local group = selected and "GrandTabActive" or "GrandTabIdle"
    local mark = selected and "GrandTabDirtyActive" or "GrandTabDirty"
    parts[#parts + 1] = ("%%#%s#%%%d@v:lua.GrandLineTabMouse@%s%%#%s#%s%%X%%#%s#%%%d@v:lua.GrandLineTabClose@ × %%X"):format(
      group, e.buf, escape(e.label), mark, e.dirty, selected and "GrandTabCloseActive" or "GrandTabClose", e.buf)
    parts[#parts + 1] = "%#GrandTabDivider#│"
    avail = avail - e.width
  end
  parts[#parts + 1] = "%#TabLineFill#%=" .. tail
  return table.concat(parts)
end

function M.refresh()
  if vim.t.grandline_mode == "focus" then return end
  local current = vim.bo.filetype
  local show = #buffers() > 0 and current ~= "grandline"
  local value = show and 2 or 1
  if vim.o.showtabline ~= value then vim.o.showtabline = value end
end

function M.setup(group)
  vim.o.tabline = "%!v:lua.GrandLineTabline()"
  api.nvim_create_autocmd({ "BufAdd", "BufDelete", "BufEnter", "FileType", "VimEnter", "TabEnter" }, {
    group = group, callback = function() vim.schedule(M.refresh) end,
  })
  api.nvim_create_autocmd("User", { group = group, pattern = "GrandLineLayout", callback = M.refresh })
end

return M
