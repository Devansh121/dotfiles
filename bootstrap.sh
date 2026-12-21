#!/usr/bin/env bash
# Fresh-machine setup (Ubuntu 22.04+): install tools, then link configs via install.sh.
#   ./bootstrap.sh            -> everything
#   ./bootstrap.sh --no-rice  -> skip the i3 rice (i3, polybar, rofi, picom, dunst)
#   ./bootstrap.sh --no-hex   -> skip Hex speech-to-text install/configuration
#   ./bootstrap.sh --no-memguard -> skip zswap, dirty sysctls, earlyoom, MemoryHigh/Low, psi-notify
#   ./bootstrap.sh --dry-run  -> print what would be installed, change nothing
# Idempotent: anything already on PATH is skipped.
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")"

rice=1 hex=1 memguard=1 dry=0
for a in "$@"; do
  case $a in
    --no-rice)     rice=0 ;;
    --no-hex)      hex=0 ;;
    --no-memguard) memguard=0 ;;
    --dry-run)     dry=1 ;;
    *) echo "unknown option: $a" >&2; exit 1 ;;
  esac
done

bin=$HOME/.local/bin opt=$HOME/.local/opt
mkdir -p "$bin" "$opt"
have() { command -v "$1" >/dev/null 2>&1; }
run() { if [ $dry -eq 1 ]; then echo "would: $*"; else echo "+ $*"; "$@"; fi; }
# download URL of the first asset in a repo's latest release matching a regex
gh_asset() { curl -fsSL "https://api.github.com/repos/$1/releases/latest" | grep -o '"browser_download_url": *"[^"]*"' | cut -d'"' -f4 | grep -E "$2" | head -1; }

# apt packages, only the missing ones
pkgs=(git curl unzip jq tmux terminator fzf ripgrep fd-find bat htop btop xdotool xclip maim slop ffmpeg tesseract-ocr tesseract-ocr-eng zbar-tools)
[ $rice -eq 1 ] && pkgs+=(i3 polybar rofi picom dunst)
missing=()
for p in "${pkgs[@]}"; do dpkg -s "$p" >/dev/null 2>&1 || missing+=("$p"); done
[ ${#missing[@]} -gt 0 ] && { run sudo apt-get update; run sudo apt-get install -y "${missing[@]}"; }

# neovim >= 0.11 (apt's is too old): official tarball into ~/.local/opt/nvim
if ! have nvim; then
  run sh -c "curl -fsSL https://github.com/neovim/neovim/releases/latest/download/nvim-linux-x86_64.tar.gz | tar -xz -C '$opt' && rm -rf '$opt/nvim' && mv '$opt/nvim-linux-x86_64' '$opt/nvim'"
  run ln -sf "$opt/nvim/bin/nvim" "$bin/nvim"
fi

# htop 3.5 from source, run as `mtop` (apt's 3.0.5 has no Ryzen temps or tabs): ~/.local/opt/htop
htop_ver=3.5.3
if [ ! -x "$opt/htop-$htop_ver/bin/htop" ]; then
  run sudo apt-get install -y build-essential pkg-config libncurses-dev libsensors-dev libcap-dev libnl-3-dev libnl-genl-3-dev
  run sh -c "cd /tmp && curl -fsSL https://github.com/htop-dev/htop/releases/download/$htop_ver/htop-$htop_ver.tar.xz | tar -xJ && cd htop-$htop_ver && CPPFLAGS=-I/usr/include/libnl3 ./configure --prefix='$opt/htop-$htop_ver' --enable-sensors --enable-delayacct --enable-capabilities && make -j\$(nproc) && make install && cd /tmp && rm -rf htop-$htop_ver"
  run ln -sfn "htop-$htop_ver" "$opt/htop"
fi

if ! have lazygit; then
  url=$(gh_asset jesseduffield/lazygit '[Ll]inux_x86_64\.tar\.gz$')
  run sh -c "curl -fsSL '$url' | tar -xz -C '$bin' lazygit"
fi

have starship || run sh -c "curl -fsSL https://starship.rs/install.sh | sh -s -- -y -b '$bin'"
have ghostty || run sudo snap install ghostty --classic
have herdr || run sh -c "curl -fsSL https://herdr.dev/install.sh | sh"

[ -d "$HOME/.tmux/plugins/tpm" ] || run git clone https://github.com/tmux-plugins/tpm "$HOME/.tmux/plugins/tpm"

# Nerd Fonts: Hack for ghostty/terminator, JetBrainsMono for the i3 rice
for font in Hack JetBrainsMono; do
  fc-list : family | grep -i "$font Nerd" >/dev/null && continue
  url=$(gh_asset ryanoasis/nerd-fonts "/$font\\.zip\$")
  fonts=$HOME/.local/share/fonts/$font
  run sh -c "mkdir -p '$fonts' && curl -fsSL -o /tmp/$font.zip '$url' && unzip -oq /tmp/$font.zip -d '$fonts' && rm /tmp/$font.zip && fc-cache -f"
done

# configs
if [ $dry -eq 1 ]; then echo "would: ./install.sh"; else ./install.sh; fi

# Hex local speech-to-text (idempotent; not stowed because Hex refuses symlinks on ~/.local/share/hex)
if [ $hex -eq 1 ]; then
  if [ $dry -eq 1 ]; then ./hex-setup.sh --dry-run; else ./hex-setup.sh; fi
fi

# Desktop responsiveness & anti-freeze (zswap, dirty sysctls, earlyoom, MemoryHigh/Low, psi-notify)
if [ $memguard -eq 1 ]; then
  if [ $dry -eq 1 ]; then ./memguard-setup.sh --dry-run; else ./memguard-setup.sh; fi
fi

# herdr + read-only Bash & gh-auto-switch Claude Code hooks, for every Claude profile (~/.claude, ~/.claude-*)
if have claude || [ -x "$bin/claude" ]; then
  for d in "$HOME"/.claude "$HOME"/.claude-*; do
    [ -f "$d/settings.json" ] && run env CLAUDE_CONFIG_DIR="$d" "$(command -v herdr || echo "$bin/herdr")" integration install claude
  done
  if [ $dry -eq 1 ]; then ./claude-hooks-setup.sh --dry-run; else ./claude-hooks-setup.sh; fi
fi

echo "done. open tmux and press prefix + I to install tmux plugins."
