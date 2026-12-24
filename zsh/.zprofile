# Login shells only, before .zshrc. Also the non-interactive login shell herdr-core uses to
# capture the environment for its terminals, so tools must be findable without .zshrc.
# Shims are added directly: `mise activate --shims` emits `export HOME=…` when PATH isn't exported.
typeset -U path
path=("$HOME/.local/bin" "$HOME/.local/share/mise/shims" $path)

# WSL only (nothing else has wslpath): herdr-core runs under systemd, which lacks the
# distro name and Windows PATH that WSL gives its own terminals.
if [[ -z "${WSL_DISTRO_NAME:-}" ]] && (( $+commands[wslpath] )); then
    export WSL_DISTRO_NAME="${${(s:\:)$(wslpath -w /)}[-1]}"
    path+=(/mnt/c/Windows(N) /mnt/c/Windows/System32(N) /mnt/c/Users/*/AppData/Local/Programs/"Microsoft VS Code"/bin(N))
fi

# Per-machine login setup (e.g. Homebrew); untracked. Last, so its PATH entries win.
[[ -f ~/.zprofile.local ]] && source ~/.zprofile.local
