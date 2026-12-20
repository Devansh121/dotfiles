#!/usr/bin/env bash
# Idempotent Hex speech-to-text install & configuration.
# Cannot be stowed directly because Hex refuses symlinks on ~/.local/share/hex
# and stores machine-specific audio/history/updater state there.
#
#   ./hex-setup.sh            -> install Hex (if missing), model, settings, labs, vocab
#   ./hex-setup.sh --dry-run  -> print actions without changing anything
set -euo pipefail

dry=0
for a in "$@"; do
  case "$a" in
    --dry-run) dry=1 ;;
    *) echo "unknown option: $a" >&2; exit 1 ;;
  esac
done

have() { command -v "$1" >/dev/null 2>&1; }
run()  { if [ "$dry" -eq 1 ]; then echo "would: $*"; else echo "+ $*"; "$@"; fi; }

# 1. Harden all directories checked by Hex's safe_user_directory() (Ubuntu's 0002 umask creates 775)
for d in \
  "${HEX_INSTALL_DIR:-$HOME/.local/bin}" \
  "${XDG_DATA_HOME:-$HOME/.local/share}/applications" \
  "${XDG_CONFIG_HOME:-$HOME/.config}/autostart" \
  "${XDG_CONFIG_HOME:-$HOME/.config}/systemd/user"
do
  run mkdir -p "$d"
  run chmod go-w "$d"
done

# 2. Install Hex if missing (managed installs self-update once installed)
hex_bin="${HEX_INSTALL_DIR:-$HOME/.local/bin}/hex"
if ! have hex && [ ! -x "$hex_bin" ]; then
  for dep in curl jq openssl; do
    have "$dep" || { echo "missing required tool for Hex installer: $dep" >&2; exit 1; }
  done
  run sh -c 'curl -fsSL https://anoma.ly/hex/install-linux.sh | sh'
fi
HEX=$(command -v hex || echo "$hex_bin")

# 3. Ensure Qwen3-ASR 1.7B is installed and selected (works even if daemon isn't running yet)
if [ "$dry" -eq 1 ]; then
  if [ -x "$HEX" ] && "$HEX" model list 2>/dev/null | grep -Eq '^\*[[:space:]]+qwen3_asr_1_7b\b'; then
    echo "ok: qwen3_asr_1_7b already selected"
  else
    run "$HEX" model install qwen3_asr_1_7b
  fi
else
  if ! "$HEX" model list 2>/dev/null | grep -Eq '^\*[[:space:]]+qwen3_asr_1_7b\b'; then
    run "$HEX" model install qwen3_asr_1_7b
  fi
fi

# 4. Daemon-backed settings require a graphical session (X11 or Wayland)
if [ -z "${DISPLAY:-}" ] && [ -z "${WAYLAND_DISPLAY:-}" ]; then
  echo "no graphical session detected; skipped daemon settings. Re-run ./hex-setup.sh from your desktop session."
  exit 0
fi

run "$HEX" start
run "$HEX" launch-at-login on

# Core settings (idempotent: exit 0 when already at target value)
run "$HEX" settings set dictation_hotkey control+space
run "$HEX" settings set paste_last_hotkey control+option+v
run "$HEX" settings set shortcut_mode toggle
run "$HEX" settings set vocabulary_boost strong

# Labs
for lab in keep-on-clipboard tech-words sound-alike-vocabulary vocabulary-spellings; do
  run "$HEX" labs on "$lab"
done

# Custom vocabulary (idempotent: replaces cleanly if spellings drifted)
prime_spellings="the prime a gen,prime a gen,the prime a jen,prime a jen,the prime a gin,prime a gin,the prime vision,the prime engine,the prime agent,prime agent,the prime again,prime again,the prime is in,prime is in,the primeagen,primeagen"
if [ "$dry" -eq 1 ]; then
  echo "would: ensure vocabulary term ThePrimeagen (16 sounds-like spellings)"
else
  if "$HEX" vocabulary list 2>/dev/null | grep -q '^ThePrimeagen\b'; then
    "$HEX" vocabulary remove "ThePrimeagen" >/dev/null
  fi
  run "$HEX" vocabulary add "ThePrimeagen" --sounds-like "$prime_spellings"
fi

# Prune default Parakeet model if still installed & not selected (saves ~700 MB)
parakeet_installed() {
  [ -x "$HEX" ] && "$HEX" model list 2>/dev/null \
    | grep -E '^[[:space:]]+parakeet_unified_en[[:space:]]' \
    | grep -v 'not installed' \
    | grep -q 'installed'
}
if parakeet_installed; then
  run "$HEX" model remove parakeet_unified_en
fi

if [ "$dry" -eq 0 ]; then
  "$HEX" status
fi
