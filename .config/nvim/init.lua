vim.g.mapleader = " "
vim.g.netrw_banner = 0
vim.g.netrw_liststyle = 3

local opt = vim.opt
opt.termguicolors = true
opt.number = true
opt.cursorline = true
opt.signcolumn = "yes"
opt.scrolloff = 5
opt.sidescrolloff = 8
opt.wrap = false
opt.breakindent = true
opt.expandtab = true
opt.shiftwidth = 2
opt.tabstop = 2
opt.smartindent = true
opt.ignorecase = true
opt.smartcase = true
opt.splitright = true
opt.splitbelow = true
opt.undofile = true
opt.completeopt = "menu,menuone,noselect,popup"
opt.wildmode = "longest:full,full"
opt.wildoptions = "pum,fuzzy"
opt.winborder = "rounded"
opt.fillchars = { eob = " " }
opt.laststatus = 3
opt.showmode = false
vim.cmd.colorscheme("ayu")

local autocmd = vim.api.nvim_create_autocmd
autocmd("FocusGained", {
  callback = function()
    if vim.g.colors_name == "ayu" then vim.cmd.colorscheme("ayu") end
  end,
})
autocmd("FileType", {
  pattern = { "lua", "c", "vim", "vimdoc", "markdown", "query" },
  callback = function() pcall(vim.treesitter.start) end,
})
autocmd("FileType", {
  pattern = { "markdown", "text", "gitcommit" },
  callback = function()
    vim.opt_local.wrap = true
    vim.opt_local.linebreak = true
  end,
})
autocmd("TextYankPost", { callback = function() vim.hl.hl_op({ timeout = 140 }) end })

local modes = {
  n = "NORMAL", i = "INSERT", v = "VISUAL", V = "V-LINE", ["\22"] = "V-BLOCK",
  c = "COMMAND", R = "REPLACE", t = "TERM", s = "SELECT",
}
function _G.ayu_status()
  local mode = vim.fn.mode()
  local name = modes[mode] or mode:upper()
  local hl = mode == "i" and "AyuInsert" or name:sub(1,1) == "V" and "AyuVisual" or "AyuMode"
  return "%#" .. hl .. "#  " .. name .. "  %#AyuFile#  %<%f %m%r%=%#AyuType# %y  %#AyuPosition#  %l:%c  %p%%  "
end
opt.statusline = "%!v:lua.ayu_status()"

local function map(key, action, desc)
  vim.keymap.set("n", key, action, { desc = desc })
end
map("<leader>e", "<cmd>Explore<cr>", "Файлы")
map("<leader>f", ":edit ", "Открыть файл · Tab для дополнения")
map("<leader>r", "<cmd>browse oldfiles<cr>", "Недавние файлы")
map("<leader>w", "<cmd>update<cr>", "Сохранить изменения")
map("<leader>b", ":buffer ", "Выбрать буфер")
map("<leader>d", vim.diagnostic.open_float, "Диагностика")
map("<leader>h", "<cmd>nohlsearch<cr>", "Убрать подсветку поиска")
vim.keymap.set({ "n", "x" }, "<leader>y", '"+y', { desc = "Копировать в Wayland" })
map("<leader>p", '"+p', "Вставить из Wayland")
require("ayu_training")
require("ayu_start")
