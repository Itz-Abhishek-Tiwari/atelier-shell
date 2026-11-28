# ==============================================================================
#  Atelier zsh: aliases and small helpers (sourced by .zshrc)
#  Rules: never shadow a builtin or a real command with something else (`test`, `info`, `rg`
#  were broken that way), and keep every alias cheap: nothing here runs at shell start.
# ==============================================================================

# ── Listing (eza) ────────────────────────────────────────────────────────────
if (( $+commands[eza] )); then
    alias ls='eza --icons=auto --group-directories-first'
    alias l='eza -1 --icons=auto --group-directories-first'
    alias ll='eza -lh --icons=auto --group-directories-first --git --time-style=relative'
    alias la='eza -lah --icons=auto --group-directories-first --git --time-style=relative'
    alias lt='eza --tree --level=2 --icons=auto --git-ignore'
    alias lta='eza --tree --level=3 -a --icons=auto --git-ignore'
fi

# ── Moving around ────────────────────────────────────────────────────────────
alias ..='cd ..'
alias ...='cd ../..'
alias ....='cd ../../..'
alias -- -='cd -'
mkcd() { mkdir -p -- "$1" && cd -- "$1"; }

# ── Better defaults ──────────────────────────────────────────────────────────
(( $+commands[bat] ))  && alias cat='bat --paging=never --style=plain' && alias catp='bat'
(( $+commands[btop] )) && alias top='btop'
alias grep='grep --color=auto'
alias diff='diff --color=auto'
alias ip='ip -color=auto'
alias df='df -h'
alias free='free -h'
alias cp='cp -iv'
alias mv='mv -iv'
alias rm='rm -Iv'          # asks once for 3+ files or -r, not for every file
alias c='clear'

# ── Git ──────────────────────────────────────────────────────────────────────
alias g='git'
alias gs='git status -sb'
alias ga='git add'
alias gaa='git add --all'
alias gc='git commit -v'
alias gcm='git commit -m'
alias gca='git commit --amend'
alias gd='git diff'
alias gds='git diff --staged'
alias gp='git push'
alias gl='git pull --rebase'
alias gco='git checkout'
alias gcb='git checkout -b'
alias gsw='git switch'
alias gbr='git branch'
alias glog='git log --graph --oneline --decorate -20'
alias gloga='git log --graph --oneline --decorate --all'
(( $+commands[lazygit] )) && alias lg='lazygit'

# ── Packages (Arch) ──────────────────────────────────────────────────────────
alias update='yay -Syu'
alias yai='yay -S'
alias yar='yay -Rns'
alias yas='yay -Ss'
alias pkginfo='pacman -Si'                       # was `info`, which hid the real info(1)
alias pkgfiles='pacman -Ql'
alias orphans='pacman -Qdt'
alias cleanorphans='sudo pacman -Rns $(pacman -Qdtq)'
alias foreign='pacman -Qm'
alias bigpkgs='pacman -Qq | xargs pacman -Qi | awk "/^Name/ {n=\$3} /^Installed Size/ {print \$4, \$5, n}" | sort -h | tail -20'

# ── Python / Node / mobile ───────────────────────────────────────────────────
alias py='python3'
alias venv='python3 -m venv .venv'
alias va='source .venv/bin/activate 2>/dev/null || source venv/bin/activate'
alias vd='deactivate'
alias req='pip install -r requirements.txt'
alias pyclean='find . -type d -name __pycache__ -prune -exec rm -rf {} + ; find . -name "*.pyc" -delete'
alias ruff-fix='ruff check --fix . && ruff format .'
alias ni='npm install'
alias nr='npm run'
alias dev='npm run dev'
alias nb='npm run build'
alias nt='npm test'                              # was `test`, which hid the shell's test builtin
alias clean-modules='rm -rf node_modules package-lock.json pnpm-lock.yaml yarn.lock && npm install'
alias rn='npx react-native'
alias expo='npx expo'
alias adbl='adb devices -l'
alias adbr='adb reverse tcp:8081 tcp:8081 && echo "✓ port 8081 reversed"'
alias sc='scrcpy --stay-awake --turn-screen-off --show-touches'
alias agy='antigravity'

# ── Tools ────────────────────────────────────────────────────────────────────
alias zj='zellij'
alias y='yazi'
# fetch: fastfetch, with an animated GIF logo in kitty (~/.local/share/atelier/fetch.gif; any
# GIF works, it isn't kept in the repo). Elsewhere (VS Code, SSH, other terminals): the plain logo.
fetch() {
    local gif=~/.local/share/atelier/fetch.gif
    if [[ $TERM == xterm-kitty && -z $SSH_CONNECTION && -r $gif ]] && (( $+commands[kitten] )); then
        fastfetch --kitty-icat "$gif" --logo-width 36 --logo-height 11 --logo-padding-top 1 "$@"
    else
        fastfetch "$@"
    fi
}
alias theme='atelier-theme'                      # theme list · theme apply tokyo-night · theme toggle-mode

# ── Desktop (Quickshell / Hyprland) ──────────────────────────────────────────
alias qs-restart='pkill -x quickshell; hyprctl dispatch "hl.dsp.exec_cmd(\"quickshell -d\")" >/dev/null'
alias qs-log='qs log -f'
alias hypr-reload='hyprctl reload'
alias hypr-errors='hyprctl configerrors'
alias shot='qs ipc call screenshot region'
alias shot-full='qs ipc call screenshot full'

# ── System ───────────────────────────────────────────────────────────────────
alias ports='ss -tulpn'
alias myip='curl -s https://ipinfo.io/ip; echo'
alias localip='ip route get 1 | awk "{print \$7; exit}"'
alias mem5='ps aux --sort=-%mem | head -n 6'
alias cpu5='ps aux --sort=-%cpu | head -n 6'
alias suspend='systemctl suspend'
alias zshreload='exec zsh'
