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

Для Radeon выбрали Mesa и RADV, для звука PipeWire и WirePlumber, для Bluetooth BlueZ. Сеанс Wayland запускается командой `niri-session` из TTY от обычного пользователя.

## Пробный профиль Niri

В [config.kdl](.config/niri/config.kdl) адаптированы идеи из [конфига Andrey0189](https://github.com/Andrey0189/arch-dotfiles/blob/master/.config/niri/config.kdl). Отступы 16 пикселей, градиентная рамка, три ширины колонок и анимации по 150 мс. Сохранили Alt+Shift вместо Caps Lock. Отдельный theme.kdl и скрипты автора не нужны.

В автозапуске Waybar, Mako, nm-applet, Blueman и Swaybg. Автоблокировка не настроена.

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
- [Fuzzel](.config/fuzzel/fuzzel.ini) открывается по Super+D или щелчку по ≡.
- Нажми на раскладку для переключения, на сеть для nmtui, на часы для даты. Щелчок по громкости открывает pavucontrol, правый щелчок выключает звук.

### Установка на ноутбуке

Запусти из каталога репозитория в домашней папке обычного пользователя. Скрипт проверяет Niri, сохраняет предыдущие версии четырёх файлов в отдельную папку в каталоге настроек и выводит её путь. Другие файлы не удаляются.

```bash
bash install.sh
```

Если есть собственный файл `waybar/config`, проверь его приоритет перед `config.jsonc`. Для применения автозапуска заверши сеанс через Super+Shift+E и снова запусти `niri-session`. Для отката скопируй сохранённые файлы обратно, а новые файлы без прежней версии убери вручную.
