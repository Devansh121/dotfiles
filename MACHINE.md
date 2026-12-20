# Machine & Setup Snapshot

Snapshot of the primary Linux workstation and voice-dictation setup (last updated 2026-12-20).

> Kept at the root of `~/dotfiles` (not in a subdirectory) so `install.sh` does not symlink it into `$HOME`.

## Hardware & OS

| Component | Details |
| --- | --- |
| **Machine** | Lenovo LOQ 15ARP9 (`83JC`, hostname `devansh-LOQ-15ARP9`) |
| **CPU** | AMD Ryzen 7 7435HS (8 cores / 16 threads, `x86_64` with AVX2) |
| **GPU** | NVIDIA GeForce RTX 4050 Laptop GPU (6,141 MiB VRAM, driver `580.178.04`, Vulkan `nvidia_icd.json`) |
| **RAM** | 23 GiB usable (~24 GB) |
| **Storage** | 512 GB NVMe (`Micron MTFDKCD512QGN-1BN1AABLA`), `/` on `/dev/nvme0n1p5` (371 GB, ~14 GB free as of 2026-12-20) |
| **Display** | 1920×1080 @ 144 Hz (`DP-2`) |
| **OS / Kernel** | Ubuntu 22.04.5 LTS (Jammy Jellyfish), `glibc 2.35`, Linux `6.8.0-149-generic` |
| **Desktop / Session** | `ubuntu:GNOME` on **X11** (`DISPLAY=:1`; optional `i3` profiles in `~/dotfiles/i3`), PulseAudio + `libasound2-plugins`, `xdotool`, `xclip`, `greenclip` |

## Speech-to-Text: Hex

Installed via [`./hex-setup.sh`](./hex-setup.sh) (which runs the official signed Linux installer into `~/.local/bin/hex`, installs `qwen3_asr_1_7b`, applies settings/labs/vocabulary, and enables autostart via `hex launch-at-login on` → `~/.config/autostart/anomaly.hex.desktop` → `hex start` → `hex.service`, with auto-updates enabled).

> **Dotfiles note:** Do **not** symlink `~/.local/share/hex` or `settings.json` directly into `~/dotfiles` — Hex explicitly refuses managed symlinks (`install-linux.sh`) and stores machine/audio-device state and history there. Reproduce via CLI commands in `bootstrap.sh` instead.

### Current configuration (`Hex 3.9.1`)

- **Model:** `qwen3_asr_1_7b` (**Qwen3-ASR 1.7B**, 2.1 GB on disk, ~2,347 MiB VRAM on Vulkan RTX 4050, ~587 MB RAM)
- **Backend:** Vulkan — NVIDIA GeForce RTX 4050 Laptop GPU
- **Hotkey:** `control+space` (`Ctrl+Space`) in `toggle` mode (tap to start, tap to stop, `Esc` to cancel)
- **Paste last dictation:** `control+option+v` (`Ctrl+Alt+V`)
- **Vocabulary boost:** `strong`
- **Enabled Labs:**
  - `keep-on-clipboard` — leaves dictated text on clipboard after auto-pasting
  - `tech-words` — standardizes common dev terms (`API`, `GitHub`, `PRs`, etc.)
  - `sound-alike-vocabulary` — fixes near-miss phonetic/split-word Vocabulary matches
  - `vocabulary-spellings` — applies explicit `"sounds like"` replacements
- **Custom Vocabulary:**
  - `ThePrimeagen` (`the prime a gen`, `prime a gen`, `the prime a jen`, `prime a jen`, `the prime a gin`, `prime a gin`, `the prime vision`, `the prime engine`, `the prime agent`, `prime agent`, `the prime again`, `prime again`, `the prime is in`, `prime is in`, `the primeagen`, `primeagen`)

### Reproducible Hex setup

Run `./hex-setup.sh` (or `./hex-setup.sh --dry-run`) from `~/dotfiles` — it is idempotent, safe on partial/stale setups, and also called automatically by [`./bootstrap.sh`](./bootstrap.sh) (pass `--no-hex` to skip).

### Local benchmark on this laptop (2026-12-20)

Measured on 3 real voice clips (`6.7s`, `11.2s`, `17.7s`) using `hex transcribe`:

| Model | Disk | VRAM | RAM | 6.7s clip | 11.2s clip | 17.7s clip | Vocab hints |
| --- | --- | --- | --- | --- | --- | --- | --- |
| `parakeet_unified_en` *(removed)* | 698 MB | 734 MiB | 474 MB | 144 ms | 503 ms | 195 ms | `bias` only |
| **`qwen3_asr_1_7b`** *(active)* | 2.1 GB | 2,347 MiB | 587 MB | 346 ms | 935 ms | 581 ms | **native `prompt`** |

## Superseded / Removed Dictation Tools

- **Handy (`0.10.0`):** Purged (`apt-get purge -y handy`) and user data removed (`~/.local/share/com.pais.handy`).
- **livedictate (`/home/devansh/livedictate`):** Custom Python/`faster-whisper` (`large-v3-turbo`, 2.2 GB VRAM) dictation service built Nov 2026. Disabled via `systemctl --user disable --now livedictate.service` (repo still kept on disk).

## Core Dev Tooling Snapshot

See [`README.md`](./README.md) and [`bootstrap.sh`](./bootstrap.sh) for managed Stow packages:
- **Terminals & multiplexers:** `ghostty` (snap + cursor shaders), `terminator` (CursorFX plugin), `kitty`, `tmux` (`C-Space` prefix + resurrect), `herdr`
- **Editor & git:** `nvim` (lazy.nvim, telescope, harpoon, native LSP + mason, 99, claudecode), `lazygit`, `starship`
- **Monitoring:** `htop`, `mtop` (`htop 3.5.3` source build for Ryzen per-core temps), `btop`
- **Window managers / rice:** GNOME X11 (daily driver), `i3` (`prime` and `rice` profiles with `polybar`, `rofi`, `picom`, `dunst`)
- **AI coding tools:** T3 Code, Claude Code (`~/.claude*`), Antigravity (`agy`), Grok Build (`grok`)
