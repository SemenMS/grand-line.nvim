local M = {}
local icons = require("grandline.icons")
local modes = {
  n = { "CAPTAIN", "" }, i = { "SET SAIL", "󰚌" }, v = { "OBSERVATION HAKI", "" },
  R = { "GEAR 5", "" }, c = { "GRAND LINE", "" }, t = { "ENGINE ROOM", "" },
}
for _, variant in ipairs({ "V", "s", "S", string.char(22), string.char(19) }) do modes[variant] = modes.v end

local function mode()
  local item = modes[vim.api.nvim_get_mode().mode:sub(1, 1)] or modes.n
  return icons.pick(item[2] .. " ", "") .. item[1]
end

local function language()
  local ft = vim.bo.filetype
  if ft == "" or vim.bo.buftype ~= "" or ft == "netrw" then return "" end
  return icons.pick(icons.file(ft) .. " ", "") .. ft
end

local function encoding()
  local value = vim.bo.fileencoding
  return (value ~= "" and value or vim.o.encoding):upper()
end

local function progress()
  local line, total = vim.fn.line("."), vim.fn.line("$")
  local percent = math.floor((line / math.max(1, total)) * 100)
  if vim.o.columns < 91 then return tostring(percent) .. "%%" end
  local lit = math.floor(percent / 25 + 0.5)
  return ("▰"):rep(lit) .. ("▱"):rep(4 - lit) .. (" %3d%%%%"):format(percent)
end

function M.theme()
  local p = require("grandline.theme").palette
  local function paint(color)
    return {
      a = { fg = p.ink, bg = color, gui = "bold" },
      b = { fg = p.paper, bg = p.panel },
      c = { fg = p.paper, bg = p.ocean },
      x = { fg = p.muted, bg = p.ocean },
      y = { fg = p.gold, bg = p.panel },
      z = { fg = p.ink, bg = color, gui = "bold" },
    }
  end
  return {
    normal = paint(p.gold), insert = paint(p.green), visual = paint(p.blue),
    replace = paint(p.violet), command = paint(p.red), terminal = paint(p.blue),
    inactive = { c = { fg = p.muted, bg = p.ocean } },
  }
end

function M.options()
  local nerd = icons.nerd()
  local function room(width) return function() return vim.o.columns >= width end end
  return {
    options = {
      theme = M.theme(), globalstatus = true,
      disabled_filetypes = { statusline = { "grandline", "grandline-manga", "grandline-picker" } },
      section_separators = nerd and { left = "", right = "" } or "",
      component_separators = "│",
    },
    sections = {
      lualine_a = { mode },
      lualine_b = { { "branch", icon = icons.pick("", "git"), cond = room(56) }, { "diff", cond = room(97) } },
      lualine_c = {
        { "filename", path = 1, shorting_target = 36, symbols = { modified = "●", readonly = "RO", unnamed = "[New file]" },
          cond = function() return vim.bo.buftype == "" and vim.bo.filetype ~= "netrw" end },
        { function()
          if vim.bo.buftype == "terminal" then return "Engine Room" end
          if vim.bo.filetype == "netrw" or vim.bo.filetype == "grandline-sunny" then return "Thousand Sunny" end
          return ""
        end },
        { "diagnostics", sources = { "nvim_diagnostic" },
          symbols = nerd and { error = "󰅚 ", warn = "󰀪 ", info = "󰋽 ", hint = "󰌶 " }
            or { error = "E:", warn = "W:", info = "I:", hint = "H:" },
          cond = function() return vim.bo.buftype == "" and vim.o.columns >= 61 end },
      },
      lualine_x = {
        { function() return icons.pick("󰋩  ", "") .. "WANTED" end,
          cond = function() return vim.bo.buftype == "" and vim.bo.filetype ~= "netrw" and vim.o.columns >= 112 end,
          on_click = function(_, button) if button == "l" then vim.cmd.Manga() end end },
        { language, cond = room(58) },
        { encoding, cond = function() return vim.bo.buftype == "" and vim.o.columns >= 75 end },
      },
      lualine_y = { { function() return "LOG POSE" end, cond = room(103) }, progress },
      lualine_z = { "location" },
    },
  }
end

return M
