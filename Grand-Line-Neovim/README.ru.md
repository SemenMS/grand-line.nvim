# Grand Line — Neovim Edition

Тёмное оформление Neovim в стиле One Piece. В профиле есть стартовый экран, проводник Thousand Sunny, галерея WANTED, статусная строка Log Pose, шесть палитр и три режима интерфейса.

[Стартовый экран](previews/dashboard.png) · [Редактор](previews/editor.png) · [Manga Mode](previews/manga.png) · [Поиск](previews/search.png) · [English](README.md)

## Установка

Нужны **Neovim 0.13 или новее** и **Git**. В Linux и macOS распакуй ZIP или клонируй репозиторий. В Windows эти команды можно выполнить внутри WSL. Открой терминал в корне репозитория и запусти установку в отдельный профиль.

```sh
sh ./install.sh
NVIM_APPNAME=grand-line nvim
```

Файлы будут в `${XDG_CONFIG_HOME:-$HOME/.config}/grand-line`. Обычная команда `nvim` продолжит открывать твой прежний профиль. Для установки в качестве основного профиля используй `sh ./install.sh --default`. Установщик остановится, если целевая папка уже существует.

На первом запуске lazy.nvim скачает плагины. Команда `:Lazy` покажет их состояние, а `:Lazy restore` применит версии из `lazy-lock.json`. Чтобы выбрать серверы вручную через `:Mason`, запусти профиль с `GRAND_LINE_MASON_AUTO=0 NVIM_APPNAME=grand-line nvim`.

Для поиска по проекту используется ripgrep. Kitty показывает PNG напрямую. ImageMagick нужен для JPEG, WebP и цветных полублоков в других терминалах. Дополнительные парсеры Treesitter требуют `tree-sitter` и компилятор C.

| Клавиши | Действие |
| --- | --- |
| `:GrandLine` | Стартовый экран |
| `Ctrl-b` или `Space e` | Показать или скрыть Thousand Sunny |
| `Space g m` или `:Manga` | Показать или скрыть WANTED |
| `[i` и `]i` | Листать иллюстрации |
| `Space g i` | Выбрать режим интерфейса |
| `Space g f` и `Space g v` | Переключить Focus Mode или Manga Mode |
| `Space f f` и `Space f g` | Поиск файлов и текста |
| `Space g t` | Выбрать палитру |
| `Space g e` | Открыть терминал |
| `Space g ?` | Подсказки по клавишам |
| `:GrandLineIcons` | Сменить Nerd Font на простые знаки |

В комплекте две фан-иллюстрации и два отдельных кадра с обложки. Чтобы использовать собственные файлы, добавь их в `~/Pictures/Grand Line Manga/` или передай другой путь через `GRAND_LINE_MANGA_DIR`. Режимы вывода `cells` и `ascii` задаются переменной `GRAND_LINE_RENDER`. Для простых значков при запуске можно установить `GRAND_LINE_PLAIN=1`.

Перед публикацией распакуй ZIP и загружай в GitHub **содержимое** папки `Grand-Line-Neovim`. Тогда README, установщик и код окажутся в корне репозитория.
