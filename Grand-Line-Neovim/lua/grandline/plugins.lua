local M = {}
M.servers = { "lua_ls", "bashls", "clangd", "pyright", "rust_analyzer", "ts_ls", "jsonls", "yamlls", "html", "cssls" }

local requested = {}
local languages = {
  bash = true, c = true, cpp = true, css = true, html = true, javascript = true,
  json = true, lua = true, markdown = true, python = true, rust = true,
  toml = true, typescript = true, vim = true, yaml = true,
}

local function highlight(buf)
  if not vim.api.nvim_buf_is_valid(buf) or vim.bo[buf].buftype ~= "" then return end
  local lang = vim.treesitter.language.get_lang(vim.bo[buf].filetype)
  if not lang then return end
  if pcall(vim.treesitter.start, buf, lang) then return end
  if languages[lang] and not requested[lang] and vim.fn.executable("tree-sitter") == 1
    and #vim.api.nvim_list_uis() > 0 then
    requested[lang] = true
    local ts = require("nvim-treesitter")
    ts.install({ lang }):await(function()
      vim.schedule(function()
        if vim.api.nvim_buf_is_valid(buf) then pcall(vim.treesitter.start, buf, lang) end
      end)
    end)
  end
end

function M.setup(group)
  local dir = vim.fn.stdpath("data") .. "/lazy/"
  local path = dir .. "lazy.nvim"
  vim.api.nvim_create_autocmd("FileType", {
    group = group, callback = function(ev) highlight(ev.buf) end,
  })
  if not vim.uv.fs_stat(path) and vim.fn.executable("git") == 1 then
    vim.fn.system({ "git", "clone", "--filter=blob:none", "https://github.com/folke/lazy.nvim.git", path })
  end
  if not vim.uv.fs_stat(path) then
    vim.notify("Shipwright · lazy.nvim unavailable", vim.log.levels.WARN)
    return
  end
  vim.opt.rtp:prepend(path)

  local specs = {
    { "nvim-treesitter/nvim-treesitter", lazy = true, build = ":TSUpdate" },
    { "neovim/nvim-lspconfig", lazy = false },
    { "williamboman/mason.nvim", cmd = { "Mason", "MasonInstall", "MasonUpdate", "MasonLog" }, config = true },
    {
      "williamboman/mason-lspconfig.nvim",
      event = { "BufReadPre", "BufNewFile" },
      dependencies = { "williamboman/mason.nvim", "neovim/nvim-lspconfig" },
      opts = {
        ensure_installed = vim.env.GRAND_LINE_MASON_AUTO == "0" and {} or M.servers,
        automatic_installation = vim.env.GRAND_LINE_MASON_AUTO ~= "0",
      },
    },
    { "hrsh7th/cmp-nvim-lsp", lazy = true },
    {
      "hrsh7th/nvim-cmp", event = "InsertEnter",
      dependencies = { "hrsh7th/cmp-nvim-lsp", "hrsh7th/cmp-buffer", "hrsh7th/cmp-path",
        "L3MON4D3/LuaSnip", "saadparwaiz1/cmp_luasnip" },
      config = function()
        local cmp = require("cmp")
        cmp.setup({
          snippet = { expand = function(args) require("luasnip").lsp_expand(args.body) end },
          window = {
            completion = cmp.config.window.bordered({ winhighlight = "Normal:Pmenu,FloatBorder:FloatBorder,CursorLine:PmenuSel,Search:None" }),
            documentation = cmp.config.window.bordered({ winhighlight = "Normal:NormalFloat,FloatBorder:FloatBorder,Search:None" }),
          },
          formatting = {
            fields = { "abbr", "kind", "menu" },
            format = function(entry, item)
              local sources = { nvim_lsp = "LSP", luasnip = "Snippet", path = "Path", buffer = "Buffer" }
              item.abbr = require("grandline.surface").clip(item.abbr, math.max(16, math.min(48, vim.o.columns - 30)))
              item.menu = sources[entry.source.name] or ""
              return item
            end,
          },
          mapping = cmp.mapping.preset.insert({
            ["<C-Space>"] = cmp.mapping.complete(),
            ["<CR>"] = cmp.mapping.confirm({ select = false }),
            ["<Tab>"] = cmp.mapping.select_next_item(),
            ["<S-Tab>"] = cmp.mapping.select_prev_item(),
          }),
          sources = cmp.config.sources({ { name = "nvim_lsp" }, { name = "luasnip" }, { name = "path" } }, { { name = "buffer" } }),
        })
      end,
    },
    { "nvim-lualine/lualine.nvim", opts = function() return require("grandline.status").options() end },
  }
  if vim.fn.isdirectory(dir .. "nvim-tree.lua") == 1 then
    specs[#specs + 1] = {
      "nvim-tree/nvim-tree.lua", lazy = true,
      opts = { view = { width = 29 }, renderer = { root_folder_label = "Thousand Sunny" } },
    }
  end
  require("lazy").setup(specs, {
    checker = { enabled = false }, change_detection = { notify = false },
  })

  local ok, cmp_lsp = pcall(require, "cmp_nvim_lsp")
  if ok then vim.lsp.config("*", { capabilities = cmp_lsp.default_capabilities() }) end
  vim.lsp.enable(M.servers)
  vim.api.nvim_create_autocmd("ColorScheme", {
    group = group,
    callback = function()
      if vim.tbl_contains(require("grandline.theme").variants, vim.g.colors_name) then
        local options = require("grandline.status").options()
        vim.schedule(function()
          if vim.tbl_contains(require("grandline.theme").variants, vim.g.colors_name) then
            require("lualine").setup(options)
            local layout = require("grandline.layout")
            if layout.mode() == "focus" then layout.reconcile() end
          end
        end)
      end
    end,
  })
end

return M
