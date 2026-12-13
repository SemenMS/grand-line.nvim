local M = {}
local api = vim.api
local surface = require("grandline.surface")
local visible

function M.show(title, message, level)
  if #api.nvim_list_uis() == 0 or vim.o.columns < 55 or vim.o.lines < 12 then
    vim.notify(title .. " · " .. message, level)
    return
  end
  if visible and api.nvim_win_is_valid(visible) then api.nvim_win_close(visible, true) end
  local width = math.max(23, math.min(49, vim.fn.strdisplaywidth(message) + 4))
  local color = level == vim.log.levels.WARN and "DiagnosticWarn" or "GrandMeta"
  local buf = api.nvim_create_buf(false, true)
  vim.bo[buf].bufhidden = "wipe"
  local lines = { "  " .. surface.clip(message, width - 4) }
  api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  local win = api.nvim_open_win(buf, false, {
    relative = "editor", anchor = "NE", row = 2, col = vim.o.columns - 2, width = width,
    height = #lines, border = "rounded", zindex = 75, style = "minimal", focusable = false,
    title = { { "  " .. title .. "  ", color } },
  })
  vim.wo[win].winhighlight = "NormalFloat:GrandGallery,FloatBorder:GrandGoldRule"
  visible = win
  vim.defer_fn(function()
    if api.nvim_win_is_valid(win) then api.nvim_win_close(win, true) end
    if visible == win then visible = nil end
  end, 2800)
end

return M
