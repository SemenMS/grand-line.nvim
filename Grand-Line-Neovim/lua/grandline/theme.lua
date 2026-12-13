local M = {}
local base = {
  ink = "#0B0E14", ocean = "#121824", panel = "#1C2636", selection = "#29374B",
  gallery = "#10131B", brass = "#876739", line = "#141B27", guide = "#344257",
  active = "#28222A", title_bg = "#6E343B",
  edge = "#445871", muted = "#929FB2", paper = "#E2DDD2", white = "#F5EFE3",
  flag = "#D94A4A", red = "#F08080", gold = "#E8B85C", blue = "#64BBD5",
  green = "#86C49F", violet = "#C4A5E8", coral = "#E6A686",
  added = "#172A25", changed = "#172B38", removed = "#32212B",
}
M.variants = { "grand-line", "gear-5", "pirate-king", "zoro", "marineford", "void-century" }
local variants = {
  ["grand-line"] = {},
  ["gear-5"] = { ink = "#111019", ocean = "#191726", panel = "#262237", selection = "#37314B", gold = "#DCCBFA", blue = "#B9BADA" },
  ["pirate-king"] = { ink = "#100E0B", ocean = "#191611", panel = "#282118", selection = "#392D1D", gold = "#F5C568", blue = "#D0B996" },
  zoro = { ink = "#0C1411", ocean = "#121E1A", panel = "#1B2B25", selection = "#283B30", gold = "#B8D398", blue = "#80C6B3" },
  marineford = { ink = "#150F14", ocean = "#211720", panel = "#30212B", selection = "#432938", gold = "#F0A184", blue = "#A6BBDD" },
  ["void-century"] = { ink = "#120E1A", ocean = "#1D1628", panel = "#2D213B", selection = "#392D4D", gold = "#DAB0F2", blue = "#AFAAF9" },
}

function M.load(name)
  assert(variants[name], "Unknown Grand Line palette")
  local p = vim.tbl_extend("force", base, variants[name])
  if name ~= "grand-line" then
    p.gallery, p.line, p.active = p.ocean, p.ocean, p.panel
  end
  M.palette = p
  vim.o.background = "dark"
  vim.cmd.highlight("clear")
  vim.g.colors_name = name

  local groups = {
    Normal = { fg = p.paper, bg = p.ink }, NormalNC = { fg = p.paper, bg = p.ink },
    NormalFloat = { fg = p.paper, bg = p.ocean }, FloatBorder = { fg = p.edge, bg = p.ocean },
    FloatTitle = { fg = p.gold, bg = p.ocean, bold = true }, FloatFooter = { fg = p.muted, bg = p.ocean },
    Cursor = { fg = p.ink, bg = p.gold }, CursorLine = { bg = p.line },
    CursorColumn = { bg = p.ocean }, ColorColumn = { bg = p.ocean },
    LineNr = { fg = "#78879D" }, CursorLineNr = { fg = p.gold, bg = p.line, bold = true },
    SignColumn = { bg = p.ink }, FoldColumn = { fg = p.edge }, Folded = { fg = p.muted, bg = p.panel },
    EndOfBuffer = { fg = p.ink }, WinSeparator = { fg = p.edge, bg = p.ink },
    Visual = { bg = p.selection }, VisualNOS = { bg = p.panel },
    Search = { fg = p.ink, bg = p.gold }, IncSearch = { fg = p.ink, bg = p.red, bold = true },
    MatchParen = { fg = p.blue, bg = p.selection, bold = true },
    Pmenu = { fg = p.paper, bg = p.ocean }, PmenuSel = { fg = p.white, bg = p.selection, bold = true },
    PmenuSbar = { bg = p.panel }, PmenuThumb = { bg = p.edge },
    PmenuMatch = { fg = p.gold, bold = true }, PmenuMatchSel = { fg = p.gold, bold = true },
    MsgArea = { fg = p.paper, bg = p.ink }, MsgSeparator = { fg = p.edge, bg = p.ocean },
    StatusLine = { fg = p.paper, bg = p.ocean }, StatusLineNC = { fg = p.muted, bg = p.ocean },
    WinBar = { fg = p.gold, bg = p.ocean, bold = true }, WinBarNC = { fg = p.muted, bg = p.ocean },
    TabLine = { fg = p.muted, bg = p.ocean }, TabLineFill = { fg = p.muted, bg = p.gallery },
    TabLineSel = { fg = p.gold, bg = p.panel, bold = true },
    Directory = { fg = p.blue, bold = true }, Title = { fg = p.gold, bold = true },
    Comment = { fg = p.muted, italic = true }, NonText = { fg = p.edge },
    Whitespace = { fg = p.guide }, SpecialKey = { fg = p.muted },
    Constant = { fg = p.violet }, String = { fg = p.green }, Number = { fg = p.coral },
    Identifier = { fg = p.paper }, Function = { fg = p.blue, bold = true },
    Statement = { fg = p.red }, Operator = { fg = p.violet },
    PreProc = { fg = p.violet }, Type = { fg = p.gold }, Special = { fg = p.violet },
    Delimiter = { fg = p.muted }, Todo = { fg = p.ink, bg = p.gold, bold = true },
    DiffAdd = { bg = p.added }, DiffChange = { bg = p.changed },
    DiffDelete = { fg = p.red, bg = p.removed }, DiffText = { fg = p.blue, bg = p.selection },
    Added = { fg = p.green }, Changed = { fg = p.gold }, Removed = { fg = p.red },
    SpellBad = { undercurl = true, sp = p.red }, SpellCap = { undercurl = true, sp = p.blue },
    SpellLocal = { undercurl = true, sp = p.green }, SpellRare = { undercurl = true, sp = p.violet },
    GrandLogo = { fg = p.gold, bold = true }, GrandFlag = { fg = p.red, bold = true },
    GrandMeta = { fg = p.blue, bold = true }, GrandMuted = { fg = p.muted },
    GrandRule = { fg = p.edge }, GrandPanel = { fg = p.paper, bg = p.ocean },
    GrandKey = { fg = p.gold, bg = p.panel, bold = true }, GrandAction = { fg = p.paper, bold = true },
    GrandImage = { fg = p.edge, bg = p.gallery }, GrandRail = { fg = p.blue },
    GrandRailTrack = { fg = p.edge }, GrandProject = { fg = p.green },
    GrandGallery = { fg = p.paper, bg = p.gallery },
    GrandGoldRule = { fg = p.brass },
    GrandPosterTitle = { fg = p.gold, bold = true },
    GrandPosterName = { fg = p.white, bold = true },
    GrandSunny = { fg = p.paper, bg = p.ocean },
    GrandSunnyTitle = { fg = p.ink, bg = p.gold, bold = true },
    GrandSunnyProject = { fg = p.blue, bg = p.ocean, bold = true },
    GrandTreeIndent = { fg = p.guide },
    GrandTreeIcon = { fg = p.blue },
    GrandTreeText = { fg = p.muted },
    GrandTreeHover = { bg = p.panel },
    GrandTreeActive = { bg = p.active },
    GrandTreeActiveText = { fg = p.white, bold = true },
    GrandTabBrand = { fg = p.paper, bg = p.title_bg, bold = true },
    GrandTabActive = { fg = p.gold, bg = p.active, bold = true },
    GrandTabIdle = { fg = p.muted, bg = p.ocean },
    GrandTabClose = { fg = p.muted, bg = p.ocean },
    GrandTabDivider = { fg = p.edge, bg = p.gallery },
    GrandTabCloseActive = { fg = p.red, bg = p.active, bold = true },
    GrandTabDirty = { fg = p.red, bg = p.ocean },
    GrandTabDirtyActive = { fg = p.red, bg = p.active },
    GrandPickerTitle = { fg = p.gold, bg = p.panel, bold = true },
    GrandPickerMatch = { fg = p.gold, bold = true },
    GrandCodeProperty = { fg = "#AAC7CB" },
    ["@variable.parameter"] = { fg = p.coral }, ["@property"] = { link = "GrandCodeProperty" },
    ["@markup.raw"] = { fg = p.green, bg = p.ocean },
    ["@markup.link.url"] = { fg = p.blue, underline = true },
    ["@markup.strong"] = { fg = p.white, bold = true },
    ["@markup.italic"] = { fg = p.paper, italic = true },
    ["@markup.strikethrough"] = { fg = p.muted, strikethrough = true },
  }
  local links = {
    CurSearch = "IncSearch", QuickFixLine = "CursorLine", WildMenu = "PmenuSel",
    WarningMsg = "DiagnosticWarn", ErrorMsg = "DiagnosticError", ModeMsg = "GrandMeta",
    MoreMsg = "GrandMeta", Question = "GrandLogo", WinBarTerm = "WinBar",
    LspInlayHint = "Comment", LspCodeLens = "Comment", LspReferenceText = "Visual",
    LspReferenceRead = "Visual", LspReferenceWrite = "Visual", LspSignatureActiveParameter = "GrandKey",
    CmpItemAbbr = "NormalFloat", CmpItemAbbrDeprecated = "Comment", CmpItemAbbrMatch = "PmenuMatch",
    CmpItemAbbrMatchFuzzy = "PmenuMatch", CmpItemMenu = "GrandMuted", CmpItemKind = "GrandMeta",
    CmpItemKindFunction = "Function", CmpItemKindMethod = "Function", CmpItemKindClass = "Type",
    CmpItemKindSnippet = "Special", CmpItemKindVariable = "Identifier", CmpItemKindConstant = "Constant",
    netrwDir = "Directory", netrwTreeBar = "GrandRule", netrwClassify = "GrandMuted",
    NvimTreeNormal = "GrandPanel", NvimTreeFolderName = "Directory",
    NvimTreeIndentMarker = "GrandRule", NvimTreeCursorLine = "PmenuSel",
    TelescopeNormal = "NormalFloat", TelescopeBorder = "FloatBorder", TelescopeTitle = "FloatTitle",
    TelescopeSelection = "PmenuSel", TelescopeMatching = "GrandPickerMatch",
    TelescopePromptTitle = "GrandPickerTitle", TelescopeResultsTitle = "GrandPickerTitle",
    TelescopePreviewTitle = "GrandPickerTitle", TelescopePromptPrefix = "GrandFlag",
    TelescopePromptNormal = "GrandPanel", TelescopePromptBorder = "FloatBorder",
    TelescopeResultsBorder = "FloatBorder", TelescopePreviewBorder = "FloatBorder",
    WhichKey = "GrandLogo",
    WhichKeyDesc = "Normal", WhichKeyGroup = "GrandMeta", WhichKeyFloat = "NormalFloat",
    GitSignsAdd = "Added", GitSignsChange = "Changed", GitSignsDelete = "Removed",
    NotifyBackground = "NormalFloat", NotifyERRORBorder = "DiagnosticError", NotifyWARNBorder = "DiagnosticWarn",
    NotifyINFOBorder = "FloatBorder", NotifyINFOTitle = "GrandMeta",
    ["@variable"] = "Identifier", ["@variable.builtin"] = "Special", ["@constructor"] = "Type",
    ["@function.builtin"] = "Function", ["@function.method"] = "Function", ["@function.call"] = "Function",
    ["@function.method.call"] = "Function", ["@type.builtin"] = "Type", ["@variable.member"] = "GrandCodeProperty",
    ["@constant.builtin"] = "Special", ["@keyword.return"] = "Statement",
    ["@lsp.type.class"] = "Type", ["@lsp.type.enum"] = "Type", ["@lsp.type.interface"] = "Type",
    ["@lsp.type.function"] = "Function", ["@lsp.type.method"] = "Function",
    ["@lsp.type.property"] = "GrandCodeProperty", ["@lsp.type.parameter"] = "@variable.parameter",
    ["@lsp.type.variable"] = "Identifier", ["@lsp.typemod.variable.readonly"] = "Constant", ["@tag"] = "Statement", ["@tag.attribute"] = "Type",
    ["@punctuation.delimiter"] = "Delimiter", ["@punctuation.bracket"] = "Delimiter",
    ["@markup.heading"] = "Title", ["@markup.heading.1"] = "Title", ["@markup.heading.2"] = "Function",
    ["@markup.heading.3"] = "Type", ["@markup.quote"] = "Comment", ["@markup.link.label"] = "Function",
    ["@markup.list"] = "GrandFlag", ["@markup.list.checked"] = "Added", ["@markup.list.unchecked"] = "GrandMuted",
  }
  for kind, hue in pairs({ Error = p.red, Warn = p.gold, Info = p.blue, Hint = p.violet, Ok = p.green }) do
    groups["Diagnostic" .. kind] = { fg = hue }
    groups["DiagnosticUnderline" .. kind] = { undercurl = true, sp = hue }
    links["DiagnosticVirtualText" .. kind] = "Diagnostic" .. kind
    links["DiagnosticFloating" .. kind] = "Diagnostic" .. kind
  end
  for name_, link in pairs(links) do groups[name_] = { link = link } end
  for name_, style in pairs(groups) do vim.api.nvim_set_hl(0, name_, style) end
  local terminal = {
    p.ink, p.red, p.green, p.gold, p.blue, p.violet, p.blue, p.paper,
    p.muted, p.red, p.green, p.gold, p.blue, p.violet, p.blue, p.white,
  }
  for i, color in ipairs(terminal) do vim.g["terminal_color_" .. (i - 1)] = color end
end

return M
