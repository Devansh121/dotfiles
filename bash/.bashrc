# ~/.bashrc: executed by bash(1) for non-login shells.
# see /usr/share/doc/bash/examples/startup-files (in the package bash-doc)
# for examples

# If not running interactively, don't do anything
case $- in
    *i*) ;;
      *) return;;
esac

# Ghostty (snap + ghostty-nvidia launcher) leaks its own environment into shells.
# Strip only what it added, so later deliberate settings (ROS, CUDA...) survive.
if [ -n "$GHOSTTY_RESOURCES_DIR" ]; then
    case "$LD_LIBRARY_PATH" in
        *ghostty-nvidia-libs*)
            # drop the launcher's link dir and empty entries (an empty entry = search cwd)
            LD_LIBRARY_PATH=$(printf '%s' "$LD_LIBRARY_PATH" | tr ':' '\n' \
                | grep -v -e ghostty-nvidia-libs -e '^$' | paste -sd: -)
            [ -n "$LD_LIBRARY_PATH" ] || unset LD_LIBRARY_PATH ;;
    esac
    # snap forces LC_ALL=C.UTF-8 over the system locale
    [ "$LC_ALL" = C.UTF-8 ] && unset LC_ALL
    # snap's gdk-pixbuf loader cache breaks GTK apps started from the shell
    case "$GDK_PIXBUF_MODULE_FILE" in */snap/ghostty/*) unset GDK_PIXBUF_MODULE_FILE ;; esac
fi

# don't put duplicate lines or lines starting with space in the history.
# See bash(1) for more options
HISTCONTROL=ignoreboth

# append to the history file, don't overwrite it
shopt -s histappend

# for setting history length see HISTSIZE and HISTFILESIZE in bash(1)
HISTSIZE=10000
HISTFILESIZE=50000
HISTTIMEFORMAT='%F %T '

# check the window size after each command and, if necessary,
# update the values of LINES and COLUMNS.
shopt -s checkwinsize

# If set, the pattern "**" used in a pathname expansion context will
# match all files and zero or more directories and subdirectories.
#shopt -s globstar

# make less more friendly for non-text input files, see lesspipe(1)
[ -x /usr/bin/lesspipe ] && eval "$(SHELL=/bin/sh lesspipe)"

# set variable identifying the chroot you work in (used in the prompt below)
if [ -z "${debian_chroot:-}" ] && [ -r /etc/debian_chroot ]; then
    debian_chroot=$(cat /etc/debian_chroot)
fi

# set a fancy prompt (non-color, unless we know we "want" color)
case "$TERM" in
    xterm-color|*-256color) color_prompt=yes;;
esac

# uncomment for a colored prompt, if the terminal has the capability; turned
# off by default to not distract the user: the focus in a terminal window
# should be on the output of commands, not on the prompt
#force_color_prompt=yes

if [ -n "$force_color_prompt" ]; then
    if [ -x /usr/bin/tput ] && tput setaf 1 >&/dev/null; then
	# We have color support; assume it's compliant with Ecma-48
	# (ISO/IEC-6429). (Lack of such support is extremely rare, and such
	# a case would tend to support setf rather than setaf.)
	color_prompt=yes
    else
	color_prompt=
    fi
fi

if [ "$color_prompt" = yes ]; then
    PS1='${debian_chroot:+($debian_chroot)}\[\033[01;32m\]\u@\h\[\033[00m\]:\[\033[01;34m\]\w\[\033[00m\]\$ '
else
    PS1='${debian_chroot:+($debian_chroot)}\u@\h:\w\$ '
fi
unset color_prompt force_color_prompt

# If this is an xterm set the title to user@host:dir
case "$TERM" in
xterm*|rxvt*)
    PS1="\[\e]0;${debian_chroot:+($debian_chroot)}\u@\h: \w\a\]$PS1"
    ;;
*)
    ;;
esac

# enable color support of ls and also add handy aliases
if [ -x /usr/bin/dircolors ]; then
    test -r ~/.dircolors && eval "$(dircolors -b ~/.dircolors)" || eval "$(dircolors -b)"
    alias ls='ls --color=auto'
    #alias dir='dir --color=auto'
    #alias vdir='vdir --color=auto'

    alias grep='grep --color=auto'
    alias fgrep='fgrep --color=auto'
    alias egrep='egrep --color=auto'
fi

# colored GCC warnings and errors
#export GCC_COLORS='error=01;31:warning=01;35:note=01;36:caret=01;32:locus=01:quote=01'

# some more ls aliases
alias ll='ls -alF'
alias la='ls -A'
alias l='ls -CF'

# Add an "alert" alias for long running commands.  Use like so:
#   sleep 10; alert
alias alert='notify-send --urgency=low -i "$([ $? = 0 ] && echo terminal || echo error)" "$(history|tail -n1|sed -e '\''s/^\s*[0-9]\+\s*//;s/[;&|]\s*alert$//'\'')"'

# Alias definitions.
# You may want to put all your additions into a separate file like
# ~/.bash_aliases, instead of adding them here directly.
# See /usr/share/doc/bash-doc/examples in the bash-doc package.

if [ -f ~/.bash_aliases ]; then
    . ~/.bash_aliases
fi

# enable programmable completion features (you don't need to enable
# this, if it's already enabled in /etc/bash.bashrc and /etc/profile
# sources /etc/bash.bashrc).
if ! shopt -oq posix; then
  if [ -f /usr/share/bash-completion/bash_completion ]; then
    . /usr/share/bash-completion/bash_completion
  elif [ -f /etc/bash_completion ]; then
    . /etc/bash_completion
  fi
fi

export NVM_DIR="$HOME/.nvm"
[ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"  # This loads nvm
[ -s "$NVM_DIR/bash_completion" ] && \. "$NVM_DIR/bash_completion"  # This loads nvm bash_completion
export JAVA_HOME=/usr/lib/jvm/java-17-openjdk-amd64

. "$HOME/.turso/env"

# CPU Profiler aliases
alias cpu-profile='/home/devansh/Downloads/jetson_cpu_profiler_v1.0/cpu_profiler.sh'
alias cpu-event='/home/devansh/Downloads/jetson_cpu_profiler_v1.0/log_event.sh'
alias cpu-analyze='/home/devansh/Downloads/jetson_cpu_profiler_v1.0/analyze_profile.py'
alias cpu-compare='/home/devansh/Downloads/jetson_cpu_profiler_v1.0/compare_profiles.py'
alias cpu-dashboard='/home/devansh/Downloads/jetson_cpu_profiler_v1.0/dashboard.py'
export PATH="$HOME/.local/bin:$PATH"
export PATH=$PATH:/usr/local/go/bin

# 10xSim Isaac Sim Controller GUI alias - added by setup_alias.sh
alias start-10xsim='/home/devansh/10xSim/start_sim_ui.sh'
. "$HOME/.cargo/env"

alias sally="CLAUDE_CONFIG_DIR=~/.claude-sally claude"

# Shared Claude profiles: each has its own config dir ~/.claude-<name>
# (settings/auth/plugins), but shares the default Claude's chat history and
# per-project memory. The linking/memory logic lives in ~/.local/bin/claude-shared
# so T3 Code can use it too (Binary path = claude-shared, CLAUDE_CONFIG_DIR set).
_claude_shared_profile() {
  local name=$1; shift
  CLAUDE_CONFIG_DIR="$HOME/.claude-$name" claude-shared "$@"
}
arfath()  { _claude_shared_profile arfath  "$@"; }
piyush()  { _claude_shared_profile piyush  "$@"; }
shivang() { _claude_shared_profile shivang "$@"; }

# bun
export BUN_INSTALL="$HOME/.bun"
export PATH="$BUN_INSTALL/bin:$PATH"


dev() {
    cd /home/devansh/Desktop/code/cc-dev && ./cli
}
export PATH="/opt/zig:$PATH"


ved() {
  local name=${1:-default}
  local config="$HOME/.claude-envs/$name"

  mkdir -p "$config"

  CLAUDE_CONFIG_DIR="$config" claude
}
# launch Obsidian detached: no terminal noise, survives closing the shell
obsidian() {
  setsid /snap/bin/obsidian "$@" >/dev/null 2>&1 < /dev/null &
  disown
}


PROMPT_COMMAND='history -a'

# >>> grok installer >>>
export PATH="$HOME/.grok/bin:$PATH"
[[ -r "$HOME/.grok/completions/bash/grok.bash" ]] && source "$HOME/.grok/completions/bash/grok.bash"
# <<< grok installer <<<

# ---------------------------------------------------------------------------
# Modern terminal UX (applies across Ghostty, Terminator, Kitty, tmux, Herdr)
# ---------------------------------------------------------------------------
export EDITOR="${EDITOR:-nvim}"

# Ubuntu packages fd-find as fdfind and bat as batcat
! command -v fd  >/dev/null 2>&1 && command -v fdfind >/dev/null 2>&1 && alias fd='fdfind'
! command -v bat >/dev/null 2>&1 && command -v batcat >/dev/null 2>&1 && alias bat='batcat'

# eza: modern ls with icons, directories first, and git status
if command -v eza >/dev/null 2>&1; then
    alias ls='eza --group-directories-first --icons=auto'
    alias ll='eza -lh --group-directories-first --icons=auto --git'
    alias la='eza -lha --group-directories-first --icons=auto --git'
    alias lt='eza --tree --level=2 --long --icons=auto --git'
fi

# fzf: fuzzy Ctrl+R (history), Ctrl+T (files), Alt+C (cd), and **<Tab> completion
if command -v fzf >/dev/null 2>&1; then
    _fd_bin=$(type -P fd || type -P fdfind || true)
    _bat_bin=$(type -P bat || type -P batcat || true)

    export FZF_DEFAULT_OPTS='--height 45% --layout=reverse --border'
    if [ -n "$_fd_bin" ]; then
        export FZF_DEFAULT_COMMAND="$_fd_bin --type f --hidden --follow --exclude .git"
        export FZF_CTRL_T_COMMAND="$FZF_DEFAULT_COMMAND"
        export FZF_ALT_C_COMMAND="$_fd_bin --type d --hidden --follow --exclude .git"
    fi
    if [ -n "$_bat_bin" ]; then
        export FZF_CTRL_T_OPTS="--preview '$_bat_bin --style=numbers --color=always --line-range :200 {} 2>/dev/null || head -n 200 {}' --preview-window=right:55%:wrap"
    fi
    if command -v eza >/dev/null 2>&1; then
        export FZF_ALT_C_OPTS="--preview 'eza --tree --level=2 --color=always --icons=auto {} 2>/dev/null || ls -la {}'"
    fi
    export FZF_CTRL_R_OPTS="--preview 'echo {}' --preview-window=down:3:wrap"

    [ -r /usr/share/doc/fzf/examples/key-bindings.bash ] && source /usr/share/doc/fzf/examples/key-bindings.bash
    [ -r /usr/share/bash-completion/completions/fzf ] && source /usr/share/bash-completion/completions/fzf

    # ff: fuzzy-find a file with syntax preview and open in nvim
    ff() {
        local bat_bin file
        bat_bin=$(type -P bat || type -P batcat || true)
        file=$(eval "${FZF_DEFAULT_COMMAND:-find . -type f}" | fzf --preview "${bat_bin:+${bat_bin} --style=numbers --color=always --line-range :200 {} 2>/dev/null || }head -n 200 {}" --preview-window=right:60%:wrap)
        [ -n "$file" ] && "${EDITOR:-nvim}" "$file"
    }

    # rgf [query]: fuzzy search inside files with ripgrep and jump to exact line in nvim
    rgf() {
        command -v rg >/dev/null 2>&1 || { echo "rgf requires ripgrep (rg)" >&2; return 1; }
        local bat_bin hit file line
        bat_bin=$(type -P bat || type -P batcat || true)
        hit=$(rg --column --line-number --no-heading --color=always --smart-case "${*:-.}" \
            | fzf --ansi --delimiter : \
                  --preview "${bat_bin:+${bat_bin} --style=numbers --color=always --highlight-line {2} {1} 2>/dev/null || }sed -n '{2}p' {1}" \
                  --preview-window 'right:60%:wrap:+{2}-10')
        [ -n "$hit" ] || return 0
        file=$(printf '%s' "$hit" | cut -d: -f1)
        line=$(printf '%s' "$hit" | cut -d: -f2)
        "${EDITOR:-nvim}" "+$line" "$file"
    }

    unset _fd_bin _bat_bin
fi

# zoxide: smart directory jumping (`z <part>`, `zi` fuzzy jump) — must load after PROMPT_COMMAND
command -v zoxide >/dev/null 2>&1 && eval "$(zoxide init bash)"

# starship: Tokyo Night prompt (~/.config/starship.toml) — must load last
[ "${TERM:-}" != "dumb" ] && command -v starship >/dev/null 2>&1 && eval "$(starship init bash)"

# cmd CPU times: user/sys CPU of the last command (like `time`), shown by starship's
# env_var.CMD_CPU module next to cmd_duration. Reads this shell's own + reaped-children
# CPU ticks from /proc/$$/stat (fields 14-17) at command start (PS0) and before the prompt.
# Must come after `starship init` so it can chain starship_precmd_user_func and PS0.
if [[ -n "${STARSHIP_SHELL-}" && -r /proc/$$/stat ]]; then
    _cmdcpu_hz=$(getconf CLK_TCK 2>/dev/null || echo 100)
    # Prints "_CMDCPU_U=<user ticks>,_CMDCPU_S=<sys ticks>,_CMDCPU_T=<µs>" for PS0's arithmetic.
    _cmdcpu_snap() {
        local s; read -r s < /proc/$$/stat; s=${s##*) }
        local -a f=($s)   # f[0] is field 3 (state), so field N is f[N-3]
        printf '_CMDCPU_U=%d,_CMDCPU_S=%d,_CMDCPU_T=%s' \
            $((f[11] + f[13])) $((f[12] + f[14])) "${EPOCHREALTIME/./}"
    }
    _cmdcpu_fmt() { printf '%d.%02ds' $(( $1 * 100 / _cmdcpu_hz / 100 )) $(( $1 * 100 / _cmdcpu_hz % 100 )); }
    _cmdcpu_precmd() {
        "${_cmdcpu_prev_user_func:-:}"
        if [[ -z "${_CMDCPU_T-}" ]]; then unset CMD_CPU; return; fi
        local s; read -r s < /proc/$$/stat; s=${s##*) }
        local -a f=($s)
        local u=$(( f[11] + f[13] - _CMDCPU_U )) sy=$(( f[12] + f[14] - _CMDCPU_S ))
        local wall_us=$(( ${EPOCHREALTIME/./} - _CMDCPU_T ))
        # Same 2s threshold as starship's cmd_duration.min_time.
        if (( wall_us < 2000000 )); then unset CMD_CPU; unset _CMDCPU_T; return; fi
        local cpu=0
        (( wall_us > 0 )) && cpu=$(( (u + sy) * 1000000 * 100 / _cmdcpu_hz / wall_us ))
        export CMD_CPU="usr $(_cmdcpu_fmt $u) sys $(_cmdcpu_fmt $sy) cpu ${cpu}%"
        unset _CMDCPU_T
    }
    [[ "${starship_precmd_user_func-}" != _cmdcpu_precmd ]] && _cmdcpu_prev_user_func=${starship_precmd_user_func-}
    starship_precmd_user_func=_cmdcpu_precmd
    # bash skips the offset arithmetic on an unset var, so expand an always-empty one.
    _CMDCPU_Z=
    PS0="${PS0-}"'${_CMDCPU_Z:$(($(_cmdcpu_snap),0)):0}'
fi
