# Runs for every zsh invocation (before .zshrc). Keep this minimal.

# mise shims, so non-interactive shells (tmux windows, Claude's Bash tool, hooks)
# find mise-managed tools. Interactive shells also run `mise activate` in .zshrc.
export PATH="$HOME/.local/share/mise/shims:$PATH"
