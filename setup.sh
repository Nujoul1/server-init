#!/usr/bin/env bash
# Install Vim/tmux and deploy this repository's dotfiles on Debian/Ubuntu.
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
DOTFILES="$SCRIPT_DIR/dotfiles"

for name in .vimrc .tmux.conf; do
  if [[ ! -f "$DOTFILES/$name" ]]; then
    echo "Missing $DOTFILES/$name" >&2
    exit 1
  fi
done

packages=()
command -v vim >/dev/null 2>&1 || packages+=(vim)
command -v tmux >/dev/null 2>&1 || packages+=(tmux)

if (( ${#packages[@]} > 0 )); then
  if ! command -v apt-get >/dev/null 2>&1; then
    echo "Automatic package installation supports Debian/Ubuntu (apt-get) only." >&2
    exit 1
  fi
  if (( EUID == 0 )); then
    apt-get update
    apt-get install -y "${packages[@]}"
  else
    sudo apt-get update
    sudo apt-get install -y "${packages[@]}"
  fi
fi

install_config() {
  local name="$1" src="$DOTFILES/$1" dst="$HOME/$1" backup
  if [[ -f "$dst" ]] && cmp -s "$src" "$dst"; then
    echo "Unchanged: $dst"
    return
  fi
  if [[ -e "$dst" || -L "$dst" ]]; then
    backup="$dst.bak.$(date +%Y%m%d-%H%M%S).$$"
    cp -a -- "$dst" "$backup"
    echo "Backup: $backup"
  fi
  install -m 0644 -- "$src" "$dst"
  echo "Installed: $dst"
}

install_config .vimrc
install_config .tmux.conf

echo "Done. Restart Vim and start a new tmux session to use the configurations."
