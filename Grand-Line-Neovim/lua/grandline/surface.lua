local M = {}

function M.text(value, group, width)
  value = value:gsub("[%c]", " ")
  return { value, group, width or vim.fn.strdisplaywidth(value) }
end

function M.clip(value, width)
  if width < 1 then return "" end
  if vim.fn.strdisplaywidth(value) <= width then return value end
  if width < 2 then return "…" end
  local s = vim.fn.strcharpart(value, 0, width - 1)
  while vim.fn.strdisplaywidth(s) >= width do s = vim.fn.strcharpart(s, 0, vim.fn.strchars(s) - 1) end
  return s .. "…"
end

function M.fill(width, group)
  width = math.max(0, width)
  return M.text((" "):rep(width), group, width)
end

function M.total(parts)
  local width = 0
  for _, part in ipairs(parts) do width = width + part[3] end
  return width
end

function M.pad(parts, width, group, center)
  local remaining = math.max(0, width - M.total(parts))
  local left = center and math.floor(remaining / 2) or 0
  local row = { M.fill(left, group) }
  vim.list_extend(row, parts)
  row[#row + 1] = M.fill(remaining - left, group)
  return row
end

function M.write(buf, namespace, rows)
  local lines, marks = {}, {}
  for y, row in ipairs(rows) do
    local chunks, col = {}, 0
    for _, piece in ipairs(row) do
      chunks[#chunks + 1] = piece[1]
      local next_col = col + #piece[1]
      if piece[2] and next_col > col then marks[#marks + 1] = { y - 1, col, next_col, piece[2] } end
      col = next_col
    end
    lines[y] = table.concat(chunks)
  end
  vim.bo[buf].modifiable = true
  vim.api.nvim_buf_clear_namespace(buf, namespace, 0, -1)
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  for _, mark in ipairs(marks) do
    vim.api.nvim_buf_set_extmark(buf, namespace, mark[1], mark[2], { end_col = mark[3], hl_group = mark[4] })
  end
  vim.bo[buf].modifiable = false
end

return M
