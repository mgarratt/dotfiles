# VS Code shell integration
[[ "$TERM_PROGRAM" == "vscode" ]] && . "$(code --locate-shell-integration-path zsh)"

# ENV vars and aliases first so later scripts can use them
source ~/.zsh/env.zsh
source ~/.zsh/aliases.zsh

# Always start tmux if it's installed, we're not already in tmux, and not in VS Code or Herdr.
# Two VS Code signals: TERM_PROGRAM is set in its integrated terminal; VSCODE_PID covers
# cases where that doesn't propagate (e.g. a re-exec'd login shell).
# Herdr terminals carry HC_TERMINAL_ID (Herdr reports TERM_PROGRAM=ghostty, so that can't tell it from Ghostty).
if (( $+commands[tmux] )) && [[ -z "$TMUX" ]] && [[ -z "${VSCODE_PID:-}" ]] && [[ "${TERM_PROGRAM:-}" != "vscode" ]] && [[ -z "${HC_TERMINAL_ID:-}" ]]; then
    TMUX_SESSION=${TMUX_SESSION:-'zsh-session'}
    # Only close the terminal once tmux has actually run. If tmux fails to start,
    # fall through to a plain shell so the error stays visible instead of the
    # window silently vanishing.
    if tmux attach -t ${TMUX_SESSION} || tmux new -s ${TMUX_SESSION}; then
        exit
    fi
    print -u2 "tmux failed to start; continuing in plain zsh"
fi

setopt autocd extendedglob nomatch long_list_jobs
unsetopt beep notify

# Toolchain versions (node, ruby, java, clojure, go, terraform, rust, …)
eval "$(mise activate zsh)"

# Install zplug on first run
if [[ ! -d ~/.zplug ]]; then
    curl -sL --proto-redir -all,https https://raw.githubusercontent.com/zplug/installer/master/installer.zsh | zsh
fi

# zplug init & self update
source ~/.zplug/init.zsh
zplug "zplug/zplug", hook-build:"zplug --self-manage"

# Load libs and plugin specs
for file in ~/.zsh/lib/*.zsh; do source "$file"; done
for file in ~/.zsh/plugins/*.zsh; do source "$file"; done

# Install any missing plugins, then load
if ! zplug check; then
    zplug install
fi
zplug load

# compinit must run before sourcing compdef-based tool integrations below.
# -C skips the per-start security audit (the dump is trusted); drop it if completions
# ever look stale. Tool completions that spawn a subshell are cached to files below.
autoload -Uz compinit && compinit -C

# Tool completions & integrations — each file no-ops when its tool is absent
for file in ~/.zsh/completions/*.zsh(N); do source "$file"; done

# Personal secrets: decrypt with sops+age and load into the environment. Work machines
# don't get the age key, so this is skipped there.
export SOPS_AGE_KEY_FILE="${SOPS_AGE_KEY_FILE:-$HOME/.config/sops/age/keys.txt}"
if [[ -f ~/.zsh/secrets.enc.env && -f "$SOPS_AGE_KEY_FILE" ]] && (( $+commands[sops] )); then
    # allexport: dotenv lines have no `export`, and child processes need these.
    setopt allexport
    source <(sops -d --output-type dotenv ~/.zsh/secrets.enc.env 2>/dev/null)
    unsetopt allexport
fi

# Per-machine config and work credentials; untracked.
[[ -f ~/.zshrc.local ]] && source ~/.zshrc.local

# Prompt
has starship && eval "$(starship init zsh)"
