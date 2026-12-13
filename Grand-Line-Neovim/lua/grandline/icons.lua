local M = {}
local file_icons = {
  lua = { "", "Lua" }, python = { "", "Py" }, rust = { "", "Rs" },
  markdown = { "", "Md" }, javascript = { "", "Js" }, typescript = { "", "Ts" },
  typescriptreact = { "", "Ts" }, javascriptreact = { "", "Js" },
  c = { "", "C" }, cpp = { "", "C+" }, sh = { "", "Sh" }, bash = { "", "Sh" },
  json = { "", "{}" }, html = { "", "<>" }, css = { "", "Css" },
  go = { "", "Go" }, toml = { "", "Cfg" }, yaml = { "", "Cfg" },
  text = { "", "Txt" }, png = { "", "Img" }, jpg = { "", "Img" },
}

function M.nerd()
  local option = vim.g.grand_line_icons
  if option ~= nil then return option end
  if vim.env.GRAND_LINE_PLAIN then return false end
  return vim.env.TERM == "xterm-kitty" or vim.env.KITTY_WINDOW_ID ~= nil or vim.env.NVIM_GUI_RUNNING ~= nil
end

function M.pick(glyph, fallback)
  return M.nerd() and glyph or fallback
end

local extensions = {
  py = "python", rs = "rust", md = "markdown", js = "javascript", ts = "typescript",
  tsx = "typescriptreact", jsx = "javascriptreact", h = "c", hpp = "cpp", yml = "yaml",
}

function M.file(kind, path)
  if (not kind or kind == "") and path then
    local ext = path:lower():match("%.([^./]+)$") or ""
    kind = extensions[ext] or ext
  end
  local pair = file_icons[kind] or { "", "·" }
  return M.pick(pair[1], pair[2])
end

return M
