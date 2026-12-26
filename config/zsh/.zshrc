# ~/.zshrc — quickshell-atelier
# Plain zsh + starship. Aliases: aliases.zsh · prompt look, fzf, keys, greeting: look.zsh.
# Colours for syntax highlighting / suggestions / fzf / bat follow the system theme
# (~/.config/atelier/theme.zsh, written by `atelier-theme apply <id>`).

### --- History ---
HISTFILE=~/.zsh_history
HISTSIZE=50000
SAVEHIST=50000
setopt EXTENDED_HISTORY SHARE_HISTORY HIST_IGNORE_ALL_DUPS HIST_IGNORE_SPACE HIST_REDUCE_BLANKS HIST_VERIFY

### --- Options ---
setopt AUTO_CD AUTO_PUSHD PUSHD_IGNORE_DUPS INTERACTIVE_COMMENTS NO_BEEP CORRECT
setopt EXTENDED_GLOB GLOB_DOTS

### --- Completion (cached; rebuilt at most once a day) ---
fpath=(~/.zsh/completions $fpath)
autoload -Uz compinit
if [[ -n ~/.zcompdump(#qN.mh+24) ]]; then compinit; else compinit -C; fi
zstyle ':completion:*' menu select
zstyle ':completion:*' matcher-list 'm:{a-zA-Z}={A-Za-z}' 'r:|[._-]=* r:|=*'   # case-insensitive, fuzzy-ish
zstyle ':completion:*' list-colors "${(s.:.)LS_COLORS}"
zstyle ':completion:*' group-name ''
zstyle ':completion:*:descriptions' format '%F{8}-- %d --%f'
zstyle ':completion:*' use-cache on
zstyle ':completion:*' cache-path ~/.cache/zsh/compcache

### --- Key bindings ---
bindkey -e
autoload -Uz up-line-or-beginning-search down-line-or-beginning-search
zle -N up-line-or-beginning-search
zle -N down-line-or-beginning-search
bindkey '^[[A' up-line-or-beginning-search      # Up: history matching what you've typed
bindkey '^[[B' down-line-or-beginning-search
bindkey '^[[1;5C' forward-word                   # Ctrl+Right
bindkey '^[[1;5D' backward-word                  # Ctrl+Left
bindkey '^[[3~' delete-char
bindkey '^[[H' beginning-of-line
bindkey '^[[F' end-of-line

### --- Editor ---
[[ -n $SSH_CONNECTION ]] && export EDITOR='vim' || export EDITOR='nvim'

### --- Environment Variables ---
export NODE_ENV=development
export QT_STYLE_OVERRIDE=qt5ct
export XDG_CURRENT_DESKTOP=KDE
export KDE_FULL_SESSION=true
export JAVA_HOME=/usr/lib/jvm/java-17-openjdk
export ANDROID_HOME=$HOME/Android/Sdk
export GOPATH=${GOPATH:-$HOME/go}            # was `$(go env GOPATH)`, which ran go on every shell start
typeset -U path                               # no duplicate PATH entries
path=(./node_modules/.bin $HOME/.local/bin $JAVA_HOME/bin
      $ANDROID_HOME/platform-tools $ANDROID_HOME/cmdline-tools/latest/bin $ANDROID_HOME/emulator
      $path $GOPATH/bin)

### --- Theme colours (syntax highlighting, suggestions, fzf, bat) ---
[[ -r ~/.config/atelier/theme.zsh ]] && source ~/.config/atelier/theme.zsh
: ${BAT_THEME:="Catppuccin Mocha"}; export BAT_THEME

### --- Plugins (system packages) ---
[[ -r /usr/share/zsh/plugins/zsh-autosuggestions/zsh-autosuggestions.zsh ]] && \
    source /usr/share/zsh/plugins/zsh-autosuggestions/zsh-autosuggestions.zsh
ZSH_AUTOSUGGEST_STRATEGY=(history completion)
[[ -r /usr/share/fzf/key-bindings.zsh ]] && source /usr/share/fzf/key-bindings.zsh   # Ctrl+R, Ctrl+T, Alt+C
[[ -r /usr/share/fzf/completion.zsh ]] && source /usr/share/fzf/completion.zsh

### --- Prompt & tools ---
# the themed copy written by atelier-theme; the linked ~/.config/starship.toml is its template
[[ -r ~/.config/atelier/starship.toml ]] && export STARSHIP_CONFIG=~/.config/atelier/starship.toml
command -v starship >/dev/null && eval "$(starship init zsh)"
command -v zoxide   >/dev/null && eval "$(zoxide init zsh --cmd cd)"   # `cd foo` jumps to your most-used "foo"; `cdi` picks with fzf
command -v rbenv    >/dev/null && eval "$(rbenv init -)"

### --- Aliases and the look (files next to this one, wherever ~/.zshrc links from) ---
_atelier_zsh=${${(%):-%x}:A:h}
[[ -r $_atelier_zsh/aliases.zsh ]] && source $_atelier_zsh/aliases.zsh
[[ -r $_atelier_zsh/look.zsh ]] && source $_atelier_zsh/look.zsh
unset _atelier_zsh

### --- Syntax highlighting must be sourced last ---
[[ -r /usr/share/zsh/plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh ]] && \
    source /usr/share/zsh/plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh
