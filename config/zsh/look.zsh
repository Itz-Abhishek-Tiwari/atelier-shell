# ==============================================================================
#  Atelier zsh: the look and the small comforts (sourced by .zshrc, after starship)
#  Colours come from the theme (~/.config/atelier/theme.zsh via atelier-theme), so
#  everything here follows the desktop theme. Nothing here forks a process at start.
# ==============================================================================

# ── Transient prompt ─────────────────────────────────────────────────────────
# The two-line starship prompt is drawn only for the line you're typing. When you press
# Enter it collapses to a dim `❯`, so the scrollback is just your commands and their output.
# (starship's PROMPT is a fixed string it evaluates each time, so it can be saved once.)
if [[ -n $PROMPT ]]; then
    typeset -g _atelier_prompt=$PROMPT _atelier_rprompt=$RPROMPT
    _atelier_collapse() {
        PROMPT='%F{8}❯%f ' RPROMPT=''
        zle .reset-prompt
    }
    _atelier_expand() { PROMPT=$_atelier_prompt RPROMPT=$_atelier_rprompt; }
    autoload -Uz add-zle-hook-widget add-zsh-hook
    add-zle-hook-widget zle-line-finish _atelier_collapse
    add-zsh-hook precmd _atelier_expand
fi

# ── fzf: one look, with previews ─────────────────────────────────────────────
# FZF_DEFAULT_OPTS (colours) comes from the theme; these add layout and previews.
export FZF_DEFAULT_OPTS="${FZF_DEFAULT_OPTS:-} --height=60% --layout=reverse --border=rounded --info=inline-right \
  --prompt='❯ ' --pointer='▌' --marker='┃' --separator='─' --scrollbar='│'"
(( $+commands[fd] )) && export FZF_DEFAULT_COMMAND='fd --type f --hidden --exclude .git' \
                     && export FZF_CTRL_T_COMMAND=$FZF_DEFAULT_COMMAND \
                     && export FZF_ALT_C_COMMAND='fd --type d --hidden --exclude .git'
export FZF_CTRL_T_OPTS="--preview 'bat --color=always --style=numbers --line-range=:200 {} 2>/dev/null || eza --tree --level=2 --icons=always {}' --preview-window=right,60%,border-left"
export FZF_ALT_C_OPTS="--preview 'eza --tree --level=2 --icons=always --color=always {}' --preview-window=right,50%,border-left"
export FZF_CTRL_R_OPTS="--preview 'echo {2..}' --preview-window=down,3,wrap,border-top --bind 'ctrl-y:execute-silent(echo -n {2..} | wl-copy)+abort' --header 'Ctrl+Y copies'"

# ── Completion menu ──────────────────────────────────────────────────────────
zstyle ':completion:*:descriptions' format '%F{blue}%B󰄾 %d%b%f'
zstyle ':completion:*:messages'     format '%F{yellow}%d%f'
zstyle ':completion:*:warnings'     format '%F{red}no matches for%f %d'
zstyle ':completion:*:corrections'  format '%F{green}%d%f %F{8}(errors: %e)%f'
zstyle ':completion:*' list-separator '─'
zstyle ':completion:*' select-prompt '%F{8}%p%f'
zstyle ':completion:*:*:kill:*:processes' list-colors '=(#b) #([0-9]#) ([0-9a-z-]#)*=34=31=33'
zstyle ':completion:*:*:*:*:processes' command 'ps -u $USER -o pid,user,comm -w -w'

# ── Coloured man pages (bat) ─────────────────────────────────────────────────
(( $+commands[bat] )) && export MANPAGER="sh -c 'col -bx | bat -l man -p'" MANROFFOPT='-c'

# ── Keys ─────────────────────────────────────────────────────────────────────
# Alt+S: put sudo in front of the line (or take it away)
_atelier_sudo() {
    [[ -z $BUFFER ]] && BUFFER=$history[$((HISTCMD-1))]
    if [[ $BUFFER == sudo\ * ]]; then BUFFER=${BUFFER#sudo }; else BUFFER="sudo $BUFFER"; fi
    CURSOR=${#BUFFER}
}
zle -N _atelier_sudo
bindkey '^[s' _atelier_sudo
# Ctrl+Z on an empty line: back to the job you just suspended
_atelier_fg() { if [[ -z $BUFFER ]]; then BUFFER=fg; zle accept-line; else zle push-input; fi }
zle -N _atelier_fg
bindkey '^Z' _atelier_fg
# Ctrl+X Ctrl+E: edit the line in $EDITOR
autoload -Uz edit-command-line
zle -N edit-command-line
bindkey '^X^E' edit-command-line

# ── A ping when a long command finishes ──────────────────────────────────────
# Anything over 20 s gets a desktop notification (useful for builds, updates, downloads).
zmodload zsh/datetime
_atelier_cmd_start=0
_atelier_cmd_name=''
_atelier_preexec() { _atelier_cmd_start=$EPOCHSECONDS; _atelier_cmd_name=$1; }
_atelier_notify() {
    local st=$? took=$(( EPOCHSECONDS - _atelier_cmd_start ))
    (( _atelier_cmd_start > 0 && took >= 20 )) || { _atelier_cmd_start=0; return; }
    _atelier_cmd_start=0
    [[ $_atelier_cmd_name == (nvim|vim|vi|less|man|ssh|htop|btop|top|lazygit|yazi|zellij|y|lg)(| *) ]] && return
    (( $+commands[notify-send] )) || return
    local m=$(( took / 60 )) s=$(( took % 60 )) t
    (( m )) && t="${m}m ${s}s" || t="${s}s"
    notify-send -a Terminal -i utilities-terminal \
        "$( (( st )) && print -n 'Failed' || print -n 'Done' ) · $t" "${_atelier_cmd_name[1,120]}" &!
}
autoload -Uz add-zsh-hook
add-zsh-hook preexec _atelier_preexec
add-zsh-hook precmd _atelier_notify

# ── Greeting ─────────────────────────────────────────────────────────────────
# One quiet line when a terminal window opens (not in nested shells, VS Code, nvim or zellij
# panes): the date, how long the machine has been up, and the theme. No commands are run.
_atelier_greet() {
    (( SHLVL > 1 )) && return
    [[ -n $NVIM || -n $ZELLIJ || $TERM_PROGRAM == vscode || -n $SSH_CONNECTION ]] && return
    local raw=$(</proc/uptime) upt; local up=${raw%%.*}
    if (( up >= 86400 )); then upt="$((up / 86400))d $((up % 86400 / 3600))h"
    elif (( up >= 3600 )); then upt="$((up / 3600))h $((up % 3600 / 60))m"
    else upt="$((up / 60))m"; fi
    local th='' first
    [[ -r ~/.config/atelier/theme.zsh ]] && { read -r first < ~/.config/atelier/theme.zsh; [[ $first == *'('*')'* ]] && th=${${first#*\(}%%\)*}; }
    print -P "%F{blue}󰣇%f  %B%D{%A, %-d %B}%b  %F{8}·  up $upt${th:+  ·  $th}%f"
}
_atelier_greet
unfunction _atelier_greet
