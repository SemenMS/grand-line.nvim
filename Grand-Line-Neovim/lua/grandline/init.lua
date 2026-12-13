local M = {}

function M.setup()
  local api = vim.api
  local dashboard = require("grandline.dashboard")
  local editor = require("grandline.editor")
  local layout = require("grandline.layout")
  local log = require("grandline.logbook")
  local group = api.nvim_create_augroup("GrandLine", { clear = true })
  local cmd = api.nvim_create_user_command

  dashboard.setup(group)
  editor.setup(group)
  layout.setup(group)
  require("grandline.tabs").setup(group)
  log.setup(group)
  cmd("GrandLine", function() dashboard.open() end, { desc = "Open Grand Line" })
  cmd("Wanted", function() dashboard.open() end, { desc = "Open the Wanted Poster dashboard" })
  cmd("Manga", dashboard.manga, { desc = "Toggle the WANTED poster" })
  cmd("GrandLineMode", function(args)
    if args.args == "" then
      local items = {
        { label = "Grand Line", id = "grand-line" },
        { label = "Focus Mode", id = "focus" },
        { label = "Manga Mode", id = "manga" },
      }
      require("grandline.picker").open("Shipwright · Interface", items, function(item) layout.set(item.id) end)
      return
    end
    if not vim.tbl_contains(layout.modes, args.args) then
      vim.notify("Shipwright · Unknown interface mode", vim.log.levels.WARN)
      return
    end
    layout.set(args.args)
  end, {
    nargs = "?", desc = "Switch interface modes",
    complete = function(lead)
      return vim.tbl_filter(function(item) return vim.startswith(item, lead) end, layout.modes)
    end,
  })
  cmd("GrandLineIcons", function()
    local icons = require("grandline.icons")
    vim.g.grand_line_icons = not icons.nerd()
    require("grandline.sunny").refresh()
    dashboard.refresh()
    local status = package.loaded.lualine
    if status then status.setup(require("grandline.status").options()) end
    layout.reconcile()
    vim.cmd.redrawtabline()
  end, { desc = "Switch between Nerd Font and plain icons" })
  cmd("GrandLineSave", function() log.save() end, { desc = "Eternal Pose · Save session" })
  cmd("GrandLineRestore", log.restore, { desc = "Eternal Pose · Restore session" })
  cmd("GrandLineRender", function()
    require("grandline.notice").show("GRAND LINE", require("grandline.art").backend())
  end, { desc = "Show image backend" })
  cmd("GrandLineTheme", function(args)
    local names = require("grandline.theme").variants
    if args.args ~= "" then
      if not vim.tbl_contains(names, args.args) then
        vim.notify("Shipwright · Unknown palette: " .. args.args, vim.log.levels.WARN)
        return
      end
      vim.cmd.colorscheme(args.args)
      return
    end
    local items = vim.tbl_map(function(name) return { label = name } end, names)
    require("grandline.picker").open("Shipwright · Palettes", items, function(item)
      vim.cmd.colorscheme(item.label)
    end)
  end, {
    nargs = "?", desc = "Switch Grand Line palettes",
    complete = function(lead)
      return vim.tbl_filter(function(name) return vim.startswith(name, lead) end, require("grandline.theme").variants)
    end,
  })

  local keys = {
    { "<C-b>", "Thousand Sunny · Toggle sidebar", dashboard.explorer },
    { "<leader>ff", "Treasure Hunt · Find files", function() require("grandline.picker").files() end },
    { "<leader>fg", "Poneglyph Search · Search text", function() require("grandline.picker").grep() end },
    { "<leader>gl", "Captain's Log · Git status", editor.git },
    { "<leader>gt", "Shipwright · Palette picker", function() vim.cmd.GrandLineTheme() end },
    { "<leader>gm", "WANTED · Toggle poster", dashboard.manga },
    { "<leader>gi", "Shipwright · Interface modes", function() vim.cmd.GrandLineMode() end },
    { "<leader>gf", "Focus Mode · Toggle", function()
      layout.set(layout.mode() == "focus" and "grand-line" or "focus")
    end },
    { "<leader>gv", "Manga Mode · Toggle gallery", function()
      layout.set(layout.mode() == "manga" and "grand-line" or "manga")
    end },
    { "]i", "WANTED · Next illustration", function() layout.step(1) end },
    { "[i", "WANTED · Previous illustration", function() layout.step(-1) end },
    { "<leader>ge", "Engine Room · Terminal", function() editor.terminal() end },
    { "<leader>gd", "Grand Line · Start screen", function() dashboard.open() end },
    { "<leader>gs", "Eternal Pose · Save session", function() log.save() end },
    { "<leader>gx", "Eternal Pose · Restore session", log.restore },
    { "<leader>ga", "Marine Alert · Line diagnostics", function() vim.diagnostic.open_float() end },
  }
  for _, key in ipairs(keys) do vim.keymap.set("n", key[1], key[3], { desc = key[2] }) end
  cmd("GrandLineKeys", function()
    local items = {}
    local function add(entries)
      for _, entry in ipairs(entries) do
        items[#items + 1] = {
          label = ("%s  %s"):format(entry[1]:gsub("<leader>", "Space "), entry[2]), action = entry[3],
        }
      end
    end
    if vim.bo.filetype == "grandline" then
      for _, route in ipairs(dashboard.routes) do
        items[#items + 1] = { label = route[1] .. "  " .. route[2] .. " · " .. route[3], action = route[5] }
      end
    end
    add(keys)
    add({
      { "<leader>w", "Save", vim.cmd.write },
      { "<leader>q", "Quit", vim.cmd.quit },
      { "<leader>e", "Thousand Sunny · Toggle sidebar", layout.toggle_sunny },
      { "K", "LSP hover", vim.lsp.buf.hover },
      { "gd", "LSP definition", vim.lsp.buf.definition },
      { "gr", "LSP references", vim.lsp.buf.references },
      { "<leader>rn", "Rename symbol", vim.lsp.buf.rename },
      { "<leader>ca", "Code action", vim.lsp.buf.code_action },
      { "[d", "Previous diagnostic", function() vim.diagnostic.jump({ count = -1 }) end },
      { "]d", "Next diagnostic", function() vim.diagnostic.jump({ count = 1 }) end },
    })
    require("grandline.picker").open("Log Pose · Keybindings", items, function(item) item.action() end)
  end, { desc = "Search keybindings" })
  vim.keymap.set("n", "<leader>g?", "<cmd>GrandLineKeys<cr>", { desc = "Log Pose · Keybindings" })
  vim.keymap.set("t", "<Esc><Esc>", [[<C-\><C-n>]], { desc = "Engine Room · Normal mode" })

  require("grandline.plugins").setup(group)
end

return M
