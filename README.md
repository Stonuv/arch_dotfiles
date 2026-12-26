# arch_dotfiles

Конфиги Arch Linux и Niri 

## Система

| Раздел | Размер | Назначение |
|---|---:|---|
| nvme0n1p1 | 1 ГиБ | FAT32, EFI и ядро в /boot |
| nvme0n1p2 | 20 ГиБ | swap для подкачки и гибернации при 16 ГиБ ОЗУ |
| nvme0n1p3 | около 932 ГиБ | ext4, корень / и домашние каталоги |

Установка через pacstrap, genfstab и arch-chroot. Выбрали ядро linux, микрокод AMD, часовой пояс Europe/Moscow, NetworkManager и синхронизацию времени через systemd-timesyncd. Содержимое swap, включая сохранённый сеанс, не шифруется.

## Где хранятся настройки

| Файл | Назначение |
|---|---|
| `/etc/fstab` | Монтирование разделов и подключение swap по UUID |
| `/boot/loader/loader.conf` | Выбор Arch по умолчанию и таймер меню на 3 секунды |
| `/boot/loader/entries/arch.conf` | Ядро, initramfs, UUID корня в root= и подкачки в resume= |
| `/etc/mkinitcpio.conf` | Сборка initramfs с systemd, без хуков LVM и LUKS |
| `/etc/locale.gen`, `/etc/locale.conf` | Локали en_US и ru_RU в UTF-8, интерфейс на английском |
| `/etc/vconsole.conf`, `/etc/hostname` | Раскладка us в консоли и имя archlinux |
| `/etc/sudoers` | Доступ группы wheel к sudo с паролем, правки через visudo |
| `~/.config/niri/config.kdl` | Раскладки, тачпад, окна, анимации, автозапуск и сочетания клавиш |

Для Radeon выбрали Mesa и RADV, для звука PipeWire и WirePlumber, для Bluetooth BlueZ. Сеанс Wayland запускается через ReGreet или командой `niri-session` из TTY от обычного пользователя.

## Профиль Niri

В [config.kdl](.config/niri/config.kdl) адаптированы идеи из [конфига Andrey0189](https://github.com/Andrey0189/arch-dotfiles/blob/master/.config/niri/config.kdl). Отступы 16 пикселей, градиентная рамка, три ширины колонок и анимации по 140 мс. Рамки шириной 3 пикселя, скругление 12 пикселей и мягкие тени. Английская и русская раскладки переключаются через `Super + Space`. Отдельный theme.kdl и скрипты автора не нужны.

В автозапуске Waybar, Mako, nm-applet, Blueman и Swaybg. Автоблокировка включается отдельно.

| Клавиши | Действие |
|---|---|
| Super+T / D / E / B | Alacritty / Fuzzel / Thunar / Firefox |
| Super+O / R / Q | Обзор / ширина колонки / закрыть окно |
| Super+1…9 | Перейти на рабочее пространство |
| Super+Alt+L | Заблокировать через Swaylock |
| Super+Shift+E | Завершить сеанс |

### Проверка без замены рабочего конфига

На ноутбуке из каталога arch_dotfiles под обычным пользователем выполни [проверку Niri](https://github.com/niri-wm/niri/blob/main/docs/wiki/Configuration%3A-Introduction.md).

```bash
XDG_CONFIG_HOME="$PWD/.config" niri validate
```

### Панель и меню в стиле Ayu Mirage

- [Waybar](.config/waybar/config.jsonc) показывает рабочие пространства, заголовок окна, часы, трей, раскладку, сеть, звук и заряд. [style.css](.config/waybar/style.css) задаёт цвета и отступы.
- [Fuzzel](.config/fuzzel/fuzzel.ini) открывается по Super+D или щелчку по значку Arch.
- Нажми на раскладку для переключения, на сеть для nmtui, на часы для даты. Щелчок по громкости открывает pavucontrol, правый щелчок выключает звук.

### Уведомления

[Настройки Mako](.config/mako/config) размещают до трёх уведомлений справа вверху. Голубая рамка означает низкий приоритет, золотая — обычный. Критические уведомления с коралловой рамкой остаются до закрытия. Super+Shift+N закрывает текущее уведомление. Для проверки выполни `notify-send "Arch Linux" "Уведомления работают"`.

### Установка на ноутбуке

Запусти из каталога репозитория в домашней папке обычного пользователя. Скрипт проверяет Niri, сохраняет предыдущие версии девяти файлов в отдельную папку в каталоге настроек и выводит её путь. Другие файлы не удаляются.

```bash
bash install.sh
```

Если есть собственный файл `waybar/config`, проверь его приоритет перед `config.jsonc`. Для применения автозапуска заверши сеанс через Super+Shift+E и снова запусти `niri-session`. Для отката скопируй сохранённые файлы обратно, а новые файлы без прежней версии убери вручную.

### v2rayN и Xray

Для VLESS + REALITY импортируй личную ссылку в v2rayN на самом ноутбуке. Установщик не меняет профили, системный прокси или режим TUN.

- **Super+Shift+V** и щелчок по индикатору SOCKS открывают v2rayN через `gtk-launch v2rayN`. Нужны GTK 3 и запись `~/.local/share/applications/v2rayN.desktop`. Автозапуск по желанию можно включить строкой `spawn-at-startup "gtk-launch" "v2rayN"` в конфиге Niri.
- [Индикатор](.config/waybar/socks-status.py) раз в 10 секунд проверяет ответ локального SOCKS5 без авторизации. Галочка подтверждает только ответ клиента. Доступность VPS проверяй отдельно. При другом порте замени 10808 в [конфиге Waybar](.config/waybar/config.jsonc).
- Импортируй [ru-direct.json](v2rayN/ru-direct.json) в правила маршрутизации v2rayN и выбери созданный профиль со стратегией `AsIs`. Нужны базы с `geoip:private` и `geosite:category-ru`. Частные IP, локальные имена, домены .ru, .su, .рф и сайты из списка идут напрямую. Остальной трафик, переданный клиенту, идёт через прокси.
- Для проверки выхода через VPS выполни `curl --proxy socks5h://127.0.0.1:10808 https://api.ipify.org` и сравни результат с внешним IP сервера.

В Git хранятся только общие правила. Ссылки подключения, ключи, базу клиентов и резервные копии сервера оставляй вне репозитория.

## Терминал в стиле Ayu Mirage

Из корня репозитория запусти от обычного пользователя:

```bash
bash install-terminal.sh --packages
```

Команда запускает полное обновление Arch через pacman и устанавливает [пакеты терминала](packages/terminal.txt). Если пакеты уже есть, достаточно `bash install-terminal.sh`. Установщик сохраняет старые файлы в папку `arch-terminal-backup.*` в каталоге настроек и добавляет одну строку подключения в конец `~/.zshrc`. Перед заменой существующей темы Zsh проверь, нет ли в файле другой инициализации Starship или плагинов.

| Конфиг | Что меняет |
|---|---|
| [Alacritty](.config/alacritty/alacritty.toml) | Палитра Ayu Mirage, JetBrainsMono Nerd Font и окно без заголовка. Закрытие через Super+Q |
| [Zsh](.config/zsh/arch-dotfiles.zsh) | История, дополнение команд, подсказки, подсветка синтаксиса и сокращения |
| [Starship](.config/starship.toml) | Текущая папка, ветка и статус Git, время долгих команд и цвет результата |
| [Fastfetch](.config/fastfetch/config.jsonc) | Система, сеанс и оборудование с иконками по команде `ff` |

Открой новый Alacritty через Super+T и выполни `zsh`. Проверь `ff`, `gs` и `ll`. Выйти можно командой `exit`. Для постоянного перехода выполни `chsh -s /usr/bin/zsh` и заново войди в учётную запись. Установщик не меняет оболочку входа.

Для отката верни файлы из показанной папки в прежние места. Файл .zshrc лежит в корне копии. Если раньше его не было, удали только добавленную строку source. Перемести созданные с нуля конфиги за пределы каталога настроек.

## Списки пакетов

Это подборка для восстановления окружения. Базовая система, загрузчик, личные профили и v2rayN устанавливаются отдельно.

- [terminal.txt](packages/terminal.txt) — терминал и оболочка.
- [pacman.txt](packages/pacman.txt) — дополнительные пакеты рабочего стола Niri. Для обоих списков выполни `sudo pacman -Syu --needed - < <(cat packages/terminal.txt packages/pacman.txt)` в Bash или Zsh.
- [aur.txt](packages/aur.txt) — необязательный Herdr. В Bash или Zsh выполни `paru -S --needed $(cat packages/aur.txt)` и проверь PKGBUILD перед сборкой.

## Оформление и блокировка

![Обои Mirage](.config/wallpapers/mirage.png)

[Обои Mirage](.config/wallpapers/mirage.png) рассчитаны на экран 16:10. Swaybg заполняет экран с сохранением пропорций. Для другого фона замени файл mirage.png после установки. Niri использует курсор Breeze размером 24.

На уже настроенном ноутбуке запусти из каталога репозитория в терминале Niri:

```bash
sudo pacman -Syu --needed adw-gtk-theme breeze-cursors papirus-icon-theme gsettings-desktop-schemas dconf swaybg swayidle swaylock
bash install.sh
bash theme.sh
```

[theme.sh](theme.sh) задаёт adw-gtk3-dark для GTK 3, предпочтение тёмной схемы для совместимых приложений, значки Papirus Dark и курсор Breeze. Скрипт выводит команду восстановления предыдущих значений GSettings. Приложения с собственной темой могут её сохранить. Чтобы обновить фон, сохрани работу, выйди через Super+Shift+E и запусти niri-session снова.

### Блокировка по желанию

Сначала нажми **Super+Alt+L** и проверь вход с паролем пользователя. [Swaylock](.config/swaylock/config) показывает раскладку и состояние Caps Lock. Переключение языка — Super+Space.

После проверки включи [блокировку](.config/swayidle/config) через 10 минут бездействия и перед сном:

```bash
touch "${XDG_CONFIG_HOME:-$HOME/.config}/swayidle/enabled"
```

Для отключения переименуй этот файл в enabled.off. Изменения вступят в силу со следующего входа в Niri. Установщик сохраняет твой выбор. Таймер не переводит ноутбук в сон.

## Графический вход в Niri

[Установщик](install-login.sh) предназначен для Arch с systemd, рабочим Niri и загрузкой в graphical.target. Запускай на ноутбуке из корня репозитория от обычного пользователя. Ключ --packages выполняет полное обновление и устанавливает [пакеты входа](packages/login.txt).

```bash
bash install-login.sh --packages
```

Сохрани напечатанную команду отката. Заверши работу в приложениях и перезагрузи ноутбук. Выбери своего пользователя и **Niri**, введи пароль. При первом входе раскладка английская. Super+Space меняет её на русскую.

- [greetd](system/greetd/config.toml) запускает Cage и ReGreet на tty1 под пользователем greeter. Автовход отключён. PAM и текущий сеанс не меняются.
- [ReGreet](system/greetd/regreet.toml) показывает часы и фон Mirage. Копия обоев в /usr/local/share/backgrounds/arch-dotfiles доступна до входа. Для обновления фона повтори установку без --packages.
- Swaylock по-прежнему отвечает за блокировку открытого сеанса.

Если экран входа не появился, нажми **Ctrl+Alt+F3**, войди своим логином и паролем и проверь журнал:

```bash
journalctl -b -u greetd --no-pager -n 60
sudo find /var/backups -maxdepth 1 -name "arch-greetd.*"
```

Для отката выполни напечатанную при установке команду вида `sudo bash /var/backups/arch-greetd.XXXXXXXX/restore.sh` с реальным именем каталога, затем `sudo reboot`. Если greetd раньше был выключен, после отката можно снова запустить `niri-session` из консоли. Установленные пакеты останутся.
