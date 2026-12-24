# Login shells only, before .zshrc. Also the non-interactive login shell herdr-core uses to
# capture the environment for its terminals, so tools must be findable without .zshrc.
# Shims are added directly: `mise activate --shims` emits `export HOME=…` when PATH isn't exported.
typeset -U path
path=("$HOME/.local/bin" "$HOME/.local/share/mise/shims" $path)
