local api = vim.api
local ns = api.nvim_create_namespace("ayu_start")
local logo = {
  "       ▄        ",
  "      ▟█▙    ●  ",
  "     ▟▀ ▜▙      ",
  "    ▟▀   ▜▙ ▄   ",
  "   ▟▀    ▄██▀█▄ ",
  "  ▝▀   ▄▀      ▀",
}

local function start()
  if vim.fn.argc() > 0 or #api.nvim_list_uis() == 0 or #api.nvim_list_wins() ~= 1
      or vim.bo.modified or vim.bo.buftype ~= "" or api.nvim_buf_get_name(0) ~= ""
      or api.nvim_buf_line_count(0) ~= 1 or api.nvim_get_current_line() ~= ""
      or vim.o.columns < 48 or vim.o.lines < 23 then return end
  local buf = api.nvim_get_current_buf()
  vim.bo.buftype = "nofile"
  vim.bo.bufhidden = "wipe"
  vim.bo.buflisted = false
  vim.bo.swapfile = false
  vim.bo.filetype = "ayu_start"
  local rows = {}
  local function line(text, hl)
    rows[#rows + 1] = { text, hl }
  end
  for _, text in ipairs(logo) do line(text, "Directory") end
  line("", "Normal")
  line("N E O V I M", "Title")
  line("", "Normal")
  local actions = {
    { "e", "Файловый менеджер", "<cmd>Explore<cr>" },
    { "f", "Открыть файл", ":edit " },
    { "r", "Недавние файлы", "<cmd>browse oldfiles<cr>" },
    { "n", "Новый файл", "<cmd>enew<cr>" },
    { "t", "Учебник Vim", "<cmd>AyuTutor<cr>" },
    { "g", "Vim-be-good", "<cmd>AyuGame<cr>" },
    { "b", "Vim-be-better", "<cmd>AyuBetter<cr>" },
    { "?", "Шпаргалка", "<cmd>AyuHelp<cr>" },
    { "c", "Настройки", function() vim.cmd.edit(vim.fn.stdpath("config") .. "/init.lua") end },
    { "q", "Выйти", "<cmd>quit<cr>" },
  }
  for _, action in ipairs(actions) do
    local text = action[2]
    line(text .. string.rep(" ", 29 - vim.fn.strdisplaywidth(text)) .. action[1], "Normal")
    vim.keymap.set("n", action[1], action[3], { buffer = buf, desc = text })
  end
  for _, key in ipairs({ "i", "a", "o" }) do
    vim.keymap.set("n", key, "<cmd>enew<cr><cmd>startinsert<cr>", { buffer = buf })
  end
  local function draw()
    if api.nvim_get_current_buf() ~= buf then return end
    local lines, pos = {}, {}
    local top = math.max(0, math.floor((vim.o.lines - #rows - 4) / 2))
    for _ = 1, top do lines[#lines + 1] = "" end
    for i, row in ipairs(rows) do
      local pad = math.max(0, math.floor((api.nvim_win_get_width(0) - vim.fn.strdisplaywidth(row[1])) / 2))
      lines[#lines + 1] = string.rep(" ", pad) .. row[1]
      pos[i] = pad
    end
    vim.bo.modifiable = true
    api.nvim_buf_set_lines(buf, 0, -1, false, lines)
    vim.bo.modifiable = false
    vim.bo.modified = false
    api.nvim_buf_clear_namespace(buf, ns, 0, -1)
    for i, row in ipairs(rows) do
      if #row[1] > 0 then
        local col = i > 9 and pos[i] + #row[1] - 1 or pos[i]
        api.nvim_buf_set_extmark(buf, ns, top+i-1, col, {
          end_col = pos[i] + #row[1], hl_group = i > 9 and "Title" or row[2],
        })
      end
    end
    api.nvim_win_set_cursor(0, { top + 10, math.max(0, pos[10] - 3) })
  end
  vim.opt_local.relativenumber = false
  vim.opt_local.number = false
  vim.opt_local.cursorline = false
  vim.opt_local.signcolumn = "no"
  vim.opt_local.statusline = "%#AyuMode#  NVIM  %*  Ayu  %=%#AyuType#  :help  "
  draw()
  local resize = api.nvim_create_autocmd("VimResized", { callback = draw })
  api.nvim_create_autocmd("BufWinLeave", {
    buffer = buf, once = true,
    callback = function()
      api.nvim_del_autocmd(resize)
      for _, opt in ipairs({ "number", "cursorline", "signcolumn", "statusline" }) do
        vim.opt_local[opt] = vim.go[opt]
      end
    end,
  })
end
api.nvim_create_autocmd("VimEnter", { once = true, callback = start })
