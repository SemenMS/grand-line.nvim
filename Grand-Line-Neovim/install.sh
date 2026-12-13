#!/bin/sh
set -eu

case "${1-}" in
  "") profile=grand-line ;;
  --default) profile=nvim ;;
  -h|--help)
    printf 'Usage: %s [--default]\n' "$0"
    printf 'Installs to the isolated grand-line profile by default. Existing configurations are left in place.\n'
    exit 0 ;;
  *) printf 'Usage: %s [--default]\n' "$0" >&2; exit 2 ;;
esac
if [ "$#" -gt 1 ]; then
  printf 'Usage: %s [--default]\n' "$0" >&2
  exit 2
fi

if ! command -v nvim >/dev/null 2>&1 || ! command -v git >/dev/null 2>&1; then
  printf 'Install Neovim 0.13+ and Git first.\n' >&2
  exit 1
fi
if ! nvim --headless -u NONE -i NONE '+lua if vim.fn.has("nvim-0.13") ~= 1 then vim.cmd.cquit() end' +qa; then
  printf 'This profile needs Neovim 0.13+.\n' >&2
  exit 1
fi

source_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
config_dir="${XDG_CONFIG_HOME:-$HOME/.config}"
target="$config_dir/$profile"
mkdir -p "$config_dir"
if ! mkdir "$target"; then
  printf 'Installation stopped at %s. Use an unused profile or keep the existing configuration under a different name.\n' "$target" >&2
  exit 1
fi

cp -R "$source_dir/init.lua" "$source_dir/lazy-lock.json" "$source_dir/lua" \
  "$source_dir/colors" "$source_dir/assets" "$target/"
printf 'Installed Grand Line in %s\n' "$target"
if [ "$profile" = grand-line ]; then
  printf 'Run: NVIM_APPNAME=grand-line nvim\n'
else
  printf 'Run: nvim\n'
fi
