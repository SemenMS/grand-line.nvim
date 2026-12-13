local M = { modes = { "grand-line", "focus", "manga" } }
local api = vim.api
local sunny = require("grandline.sunny")
local wanted = require("grandline.wanted")
local updating, queued
local prior_status

function M.mode()
  return vim.t.grandline_mode or "grand-line"
end

local function close(win)
  if win and api.nvim_win_is_valid(win) and #api.nvim_tabpage_list_wins(0) > 1 then
    api.nvim_win_close(win, false)
  end
end

local function bars(mode)
  if mode == "focus" then
    if prior_status == nil then prior_status = { vim.o.laststatus, vim.o.showtabline, vim.o.cmdheight } end
    if vim.o.laststatus ~= 0 then vim.o.laststatus = 0 end
    if vim.o.showtabline ~= 0 then vim.o.showtabline = 0 end
    if vim.o.cmdheight ~= 0 then vim.o.cmdheight = 0 end
  elseif prior_status then
    vim.o.laststatus, vim.o.showtabline, vim.o.cmdheight = unpack(prior_status)
    prior_status = nil
  end
end

local function eligible()
  local win = api.nvim_get_current_win()
  local buf = api.nvim_win_get_buf(win)
  local ft = vim.bo[buf].filetype
  if ft == "grandline-sunny" or ft == "grandline-manga" then return true end
  return vim.bo[buf].buftype == "" and (api.nvim_buf_get_name(buf) ~= "" or vim.bo[buf].modified)
    and ft ~= "netrw" and api.nvim_win_get_config(win).relative == ""
end

function M.reconcile()
  if updating or vim.v.exiting ~= vim.NIL then return end
  updating = true
  local ok, err = pcall(function()
    local mode = M.mode()
    local cols, rows = vim.o.columns, vim.o.lines
    bars(mode)
    if mode == "focus" then
      close(sunny.window())
      close(wanted.window())
      return
    end
    if mode == "manga" then
      close(sunny.window())
      local win = wanted.window()
      if win and (api.nvim_win_get_config(win).relative ~= "") ~= (cols < 87) then
        close(win)
        win = nil
      end
      if not win then wanted.open(true, M.close_wanted) end
      return
    end
    if not eligible() then return end
    local left = vim.t.grandline_sunny
    local right = vim.t.grandline_wanted
    local painter = vim.g.grand_line_auto_manga ~= false and vim.env.GRAND_LINE_AUTO_MANGA ~= "0"
    if left == nil then left = cols >= 114 and rows >= 20 end
    if right == nil then right = painter and cols >= 122 and rows >= 23 end
    if left and cols >= 56 then
      if not sunny.window() then sunny.open(false) end
    else
      close(sunny.window())
    end
    if right and cols >= 63 then
      if not wanted.window() then wanted.open(false, M.close_wanted) end
    else
      close(wanted.window())
    end
  end)
  updating = false
  if not ok then error(err) end
end

function M.set(mode)
  local was = M.mode()
  if was == mode and mode ~= "grand-line" then return end
  if was == "manga" or mode == "manga" then close(wanted.window()) end
  vim.t.grandline_mode = mode
  M.reconcile()
  vim.api.nvim_exec_autocmds("User", { pattern = "GrandLineLayout" })
end

function M.close_wanted()
  if M.mode() == "manga" then return M.set("grand-line") end
  vim.t.grandline_wanted = false
  close(wanted.window())
end

function M.toggle_wanted()
  if wanted.window() then return M.close_wanted() end
  if M.mode() == "focus" then vim.t.grandline_mode = "grand-line"; bars("grand-line") end
  vim.t.grandline_wanted = true
  wanted.open(false, M.close_wanted)
end

function M.toggle_sunny()
  if sunny.window() then
    vim.t.grandline_sunny = false
    return close(sunny.window())
  end
  if vim.o.columns < 47 then return vim.cmd.Lexplore() end
  if M.mode() ~= "grand-line" then
    close(wanted.window())
    vim.t.grandline_mode = "grand-line"
    bars("grand-line")
  end
  vim.t.grandline_sunny = true
  sunny.open(true)
end

function M.step(delta, character)
  if not wanted.window() then M.toggle_wanted() end
  wanted.step(delta, character)
end

function M.setup(group)
  api.nvim_create_autocmd({ "VimEnter", "BufWinEnter", "TabEnter", "VimResized" }, {
    group = group,
    callback = function(ev)
      if queued or updating then return end
      local tab = api.nvim_get_current_tabpage()
      queued = true
      vim.schedule(function()
        queued = false
        if not api.nvim_tabpage_is_valid(tab) or api.nvim_get_current_tabpage() ~= tab
          or #api.nvim_list_uis() == 0 then return end
        if ev.event == "VimResized" then
          local win = wanted.window()
          if win and api.nvim_win_get_config(win).relative == "" then
            api.nvim_win_set_width(win, wanted.width(M.mode() == "manga"))
          elseif win then
            local width = math.max(12, math.min(58, vim.o.columns - 6))
            api.nvim_win_set_config(win, {
              relative = "editor", row = 1, col = math.floor((vim.o.columns - width - 2) / 2),
              width = width, height = math.max(4, vim.o.lines - 5),
            })
          end
        end
        M.reconcile()
      end)
    end,
  })
  api.nvim_create_autocmd({ "BufEnter", "BufWritePost", "DirChanged", "FocusGained", "WinResized" }, {
    group = group, callback = function(ev) sunny.refresh(ev.event) end,
  })
  api.nvim_create_autocmd({ "WinResized", "TabEnter", "VimResume", "ColorScheme" }, {
    group = group, callback = wanted.refresh,
  })
  api.nvim_create_autocmd("User", { group = group, pattern = "GrandLineArt", callback = wanted.refresh })
  api.nvim_create_autocmd("QuitPre", {
    group = group, callback = function()
      local left, right = sunny.window(), wanted.window()
      local current = api.nvim_get_current_win()
      if current == left then vim.t.grandline_sunny = false; return end
      if current == right then
        vim.t.grandline_wanted = false
        if M.mode() == "manga" then vim.t.grandline_mode = "grand-line" end
        return
      end
      local editing = #api.nvim_tabpage_list_wins(0) - (left and 1 or 0) - (right and 1 or 0)
      if editing == 1 then close(left); close(right) end
    end,
  })
end

return M
