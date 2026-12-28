local api = vim.api
local function plugin(name)
  if vim.fn.globpath(vim.o.packpath, "pack/ayu/opt/" .. name) == "" then return false end
  vim.cmd.packadd(name)
  return true
end

local function lesson(chapter)
  local path = vim.fn.glob("/usr/share/vim/vim*/tutor/tutor" .. chapter .. ".ru", false, true)[1]
  if not path then
    vim.cmd("Tutor vim-0" .. chapter .. "-beginner")
    return
  end
  if vim.bo.filetype == "ayu_start" then vim.cmd.enew() else vim.cmd.tabnew() end
  vim.bo.buftype = "nofile"
  vim.bo.bufhidden = "wipe"
  vim.bo.swapfile = false
  vim.bo.undofile = false
  vim.bo.filetype = "text"
  api.nvim_buf_set_lines(0, 0, -1, false, vim.fn.readfile(path))
  api.nvim_win_set_cursor(0, { 1, 0 })
  vim.cmd("normal! zt")
  vim.notify("Vim Tutor · глава " .. chapter .. " · учебная копия · :q для выхода")
end

local function cheat()
  local lines = {
    "  VIM MOTIONS                           q или Esc — закрыть",
    "",
    "  Перемещение",
    "  h j k l       влево, вниз, вверх, вправо",
    "  w / b / e     начало следующего / предыдущего / конец слова",
    "  0 / ^ / $     начало строки / первый символ без пробела / конец",
    "  5j / 3k       на 5 строк вниз / на 3 вверх",
    "  gg / G / 8G   начало файла / конец / строка 8",
    "  Ctrl+d / u    пол-экрана вниз / вверх (с Ctrl)",
    "  f, / t,       на запятую / перед запятой в текущей строке",
    "  ; / ,         повторить f или t / в обратную сторону",
    "  /текст  n N   найти текст, следующее / предыдущее совпадение",
    "  % / zz        парная скобка / строка в центре экрана",
    "",
    "  Действие + движение или текстовый объект",
    "  d / c / y     удалить / заменить / скопировать",
    "  iw / aw       слово / слово с пробелом",
    '  ci" / di(     заменить текст в кавычках / удалить в скобках',
    "  ya{ / p       скопировать блок со скобками / вставить после",
    "  d$ / dd       удалить до конца строки / всю строку",
    "  v / V         выделение символов / строк",
    "  . / u / Ctrl+r   повторить изменение / отменить / вернуть",
    "",
    "  Практика",
    "  Space t       учебник     :AyuTutor 2   вторая глава",
    "  Space g       Vim-be-good       Space B    Vim-be-better",
    "  Space m       режим подсказок",
    "  :w / :q       сохранить / закрыть окно",
  }
  local buf = api.nvim_create_buf(false, true)
  api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  vim.bo[buf].bufhidden = "wipe"
  vim.bo[buf].modifiable = false
  vim.bo[buf].filetype = "ayu_help"
  local width, height = math.min(72, vim.o.columns - 6), math.min(#lines, vim.o.lines - 6)
  local win = api.nvim_open_win(buf, true, {
    relative = "editor", border = "rounded", width = width, height = height,
    row = math.floor((vim.o.lines - height - 2) / 2), col = math.floor((vim.o.columns - width - 2) / 2),
  })
  vim.wo[win].number = false
  vim.wo[win].relativenumber = false
  vim.wo[win].signcolumn = "no"
  vim.wo[win].wrap = true
  vim.wo[win].cursorline = false
  for i, line in ipairs(lines) do
    local heading = i == 1 or lines[i-1] == ""
    if line ~= "" then
      api.nvim_buf_set_extmark(buf, api.nvim_create_namespace("ayu_help"), i-1, 2, {
        end_col = heading and #line or (line:find("  ", 3, true) or 1) - 1,
        hl_group = heading and "Title" or "Directory",
      })
    end
  end
  for _, key in ipairs({ "q", "<Esc>", "?" }) do
    vim.keymap.set("n", key, "<cmd>close<cr>", { buffer = buf })
  end
end

local enabled
local function game(name, command)
  if vim.fn.exists(":" .. command) ~= 2 and not plugin(name) then
    return vim.notify("Выполни bash install-nvim-training.sh в arch_dotfiles")
  end
  local old = api.nvim_get_current_win()
  vim.cmd(command)
  if api.nvim_get_current_win() ~= old then
    vim.bo.filetype = "ayu_game"
    vim.wo.number = true
    vim.wo.relativenumber = enabled
  end
end

local available = plugin("nui.nvim") and plugin("hardtime.nvim")
local flag = vim.fn.stdpath("state") .. "/ayu-training-off"
enabled = available and vim.fn.filereadable(flag) == 0
local function numbers()
  vim.wo.relativenumber = enabled and vim.wo.number and (vim.bo.buftype == "" or vim.bo.filetype == "ayu_game") and vim.bo.filetype ~= "netrw"
end
if available then
  require("hardtime").setup({
    enabled = enabled, restriction_mode = "hint", disable_mouse = false,
    disabled_keys = { ["<Up>"] = false, ["<Down>"] = false, ["<Left>"] = false, ["<Right>"] = false },
    disabled_filetypes = { ayu_start = true, ayu_help = true, ayu_game = true, netrw = true },
  })
  api.nvim_create_autocmd({ "BufWinEnter", "WinEnter", "FileType" }, { callback = numbers })
  numbers()
end
local function toggle()
  if not available then return vim.notify("Выполни bash install-nvim-training.sh в arch_dotfiles") end
  if vim.fn.exists(":Hardtime") ~= 2 then return vim.notify("Hardtime запускается, повтори через секунду") end
  enabled = not enabled
  if enabled then
    vim.fn.delete(flag)
    require("hardtime").enable()
  else
    vim.fn.writefile({}, flag)
    require("hardtime").disable()
  end
  for _, win in ipairs(api.nvim_list_wins()) do api.nvim_win_call(win, numbers) end
  vim.notify("Режим обучения " .. (enabled and "включён" or "выключен"))
end

api.nvim_create_user_command("AyuTutor", function(args)
  lesson(args.args == "2" and 2 or 1)
end, { nargs = "?" })
api.nvim_create_user_command("AyuHelp", cheat, {})
api.nvim_create_user_command("AyuGame", function() game("vim-be-good", "VimBeGood") end, {})
api.nvim_create_user_command("AyuBetter", function() game("vim-be-better", "VimBeBetter") end, {})
api.nvim_create_user_command("AyuTraining", toggle, {})
for key, command in pairs({ t = "AyuTutor", g = "AyuGame", B = "AyuBetter", ["?"] = "AyuHelp", m = "AyuTraining" }) do
  vim.keymap.set("n", "<leader>" .. key, "<cmd>" .. command .. "<cr>", { desc = command })
end
