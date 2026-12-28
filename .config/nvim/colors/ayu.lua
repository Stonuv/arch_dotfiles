-- Use the desktop's active palette, or the bundled Mirage column on a fresh install.
local dir = vim.fn.stdpath("config") .. "/../ayu/"
local function read(name)
  local file = io.open(dir .. name .. ".json")
  if not file then return {} end
  local ok, data = pcall(vim.json.decode, file:read("*a"))
  file:close()
  return ok and data or {}
end
local state = read("current")
local palette = read("palette")
local c = {}
for key, row in pairs(palette) do
  c[key] = "#" .. ((state.colors or {})[key] or row[1])
end
if not c.background then
  vim.cmd.colorscheme("default")
  return
end
vim.g.colors_name = nil
vim.o.background = state.theme == "light" and "light" or "dark"
vim.cmd("highlight clear")
vim.g.colors_name = "ayu"
vim.g.ayu_variant = state.theme or "mirage"

local function paint(groups, fg, bg, extra)
  for group in groups:gmatch("%S+") do
    vim.api.nvim_set_hl(0, group, vim.tbl_extend("force", { fg = fg, bg = bg }, extra or {}))
  end
end
local bold = { bold = true }
paint("Normal NormalNC", c.text, c.background)
paint("NormalFloat Pmenu", c.text, c.panel)
paint("FloatBorder WinSeparator", c.border, c.panel)
paint("PmenuSel WildMenu IncSearch CurSearch", c.base, c.accent, bold)
paint("PmenuMatch Directory SpecialKey", c.blue)
paint("CursorLine CursorColumn ColorColumn", nil, c.panel)
paint("LineNr LineNrAbove LineNrBelow", c.muted)
paint("CursorLineNr", c.accent, c.panel, bold)
paint("NonText Whitespace EndOfBuffer", c.border)
paint("SignColumn FoldColumn", c.muted, c.background)
paint("Folded", c.secondary, c.tile)
paint("Visual VisualNOS Search", nil, c.selection)
paint("MatchParen", c.accent, c.selection, bold)
paint("StatusLine StatusLineNC", c.secondary, c.panel)
paint("AyuMode", c.base, c.accent, bold)
paint("AyuInsert", c.base, c.green, bold)
paint("AyuVisual", c.base, c.purple, bold)
paint("AyuFile", c.title, c.panel, bold)
paint("AyuType", c.blue, c.panel)
paint("AyuPosition", c.text, c.hover)
paint("Title FloatTitle Question MoreMsg", c.accent, nil, bold)
paint("Comment", c.muted, nil, { italic = true })
paint("Identifier @variable @property", c.text)
paint("Statement Keyword Conditional Repeat Exception PreProc Include @keyword", c.orange)
paint("Function @function @function.call @function.method @constructor", c.accent)
paint("String Character @string", c.green)
paint("Type Structure StorageClass Typedef @type @variable.builtin", c.blue)
paint("Constant Boolean Number Float @number @boolean", c.purple)
paint("Special SpecialChar @string.escape @attribute", c.mint)
paint("Operator @operator", c.warning)
paint("Delimiter @punctuation", c.secondary)
paint("Todo", c.base, c.mint, bold)
paint("Error ErrorMsg DiagnosticError Removed", c.error)
paint("WarningMsg DiagnosticWarn", c.warning)
paint("DiagnosticInfo Changed", c.blue)
paint("DiagnosticHint", c.mint)
paint("Added StringDelimiter", c.green)
paint("DiffAdd", c.green, c.tile)
paint("DiffChange", c.blue, c.tile)
paint("DiffText", c.title, c.selection)
paint("DiffDelete", c.red, c.tile)
for name, color in pairs({ Error = c.error, Warn = c.warning, Info = c.blue, Hint = c.mint }) do
  paint("DiagnosticUnderline" .. name, nil, nil, { undercurl = true, sp = color })
end
