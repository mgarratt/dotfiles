#!/usr/bin/env bash
#
# Provision this machine from the dotfiles repo.
# Ubuntu/apt or macOS/brew. Idempotent and defensive: it never clobbers existing files
# and bails cleanly on unsupported systems.
#
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$REPO_DIR"

# Tools installed under ~/.local/bin (mise, claude) so re-runs detect them
# instead of reinstalling.
export PATH="$HOME/.local/bin:$PATH"

green() { printf '\033[0;32m[bootstrap]\033[0m %s\n' "$*"; }
red()   { printf '\033[0;31m[bootstrap]\033[0m %s\n' "$*" >&2; }

# --- platform guard -----------------------------------------------------------
if [[ "$(uname -s)" == "Darwin" ]]; then
    PLATFORM=macos
elif command -v apt-get >/dev/null 2>&1; then
    PLATFORM=ubuntu
else
    red "Neither macOS nor apt-get found. Only Ubuntu/apt and macOS/brew are supported; leaving this system untouched."
    exit 0
fi

# --- Homebrew (macOS only) -----------------------------------------------------
if [[ "$PLATFORM" == macos ]]; then
    # xcode-select --install pops a GUI dialog it can't drive non-interactively, so
    # trigger it and stop rather than hang; re-running after it finishes picks up here.
    if ! xcode-select -p >/dev/null 2>&1; then
        red "Xcode Command Line Tools not found. Triggering the installer — finish the popup, then re-run this script."
        xcode-select --install || true
        exit 0
    fi
    if ! command -v brew >/dev/null 2>&1; then
        green "Installing Homebrew"
        NONINTERACTIVE=1 /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
    fi
    # Brew installs to /opt/homebrew on Apple Silicon, /usr/local on Intel; neither is
    # guaranteed to be on PATH yet in this shell.
    BREW_PREFIX="/usr/local"
    [[ -d /opt/homebrew ]] && BREW_PREFIX="/opt/homebrew"
    eval "$("$BREW_PREFIX/bin/brew" shellenv)"

    # macOS ships bash 3.2 (Apple froze it at the last GPLv2 release) as /bin/bash and
    # /usr/bin/env bash — no associative arrays, which the package list below needs.
    # Re-exec under Homebrew's bash 4+ once it's available.
    if (( BASH_VERSINFO[0] < 4 )); then
        [[ -x "$BREW_PREFIX/bin/bash" ]] || brew install bash
        exec "$BREW_PREFIX/bin/bash" "$REPO_DIR/$(basename "${BASH_SOURCE[0]}")" "$@"
    fi
fi

# --- system packages -----------------------------------------------------------
if [[ "$PLATFORM" == ubuntu ]]; then
    # apt package name -> command it should provide
    declare -A PKGS=(
        [zsh]=zsh [curl]=curl [git]=git [make]=make [tmux]=tmux
        [stow]=stow [age]=age [fd-find]=fdfind
        [tree]=tree [dnsutils]=dig [ripgrep]=rg
        # neovim is mise-managed (see mise config). build-essential + unzip back its plugin
        # tooling: a C compiler for treesitter parsers and ruby-lsp's native gems, and unzip
        # for mason's zip-packaged servers (e.g. terraform-ls). ripgrep backs fzf-lua's grep.
        [build-essential]=gcc [unzip]=unzip
    )
    # Under WSL there's no desktop, so the xdg-open shim (wsl package) hands URLs and
    # files to the Windows host via wslview. Only meaningful on WSL; skip elsewhere.
    if grep -qiE '(microsoft|wsl)' /proc/version 2>/dev/null; then
        PKGS[wslu]=wslview
    fi
    missing=()
    for pkg in "${!PKGS[@]}"; do
        command -v "${PKGS[$pkg]}" >/dev/null 2>&1 || missing+=("$pkg")
    done
    if (( ${#missing[@]} )); then
        green "Installing missing apt packages: ${missing[*]}"
        sudo apt-get update -qq
        sudo apt-get install -y "${missing[@]}"
    else
        green "All apt dependencies present"
    fi
else
    # brew formula name -> command it should provide. make/gcc and unzip/dig ship with
    # macOS itself (make/clang via Xcode CLT, unzip/dig in the base OS), so they're not
    # listed here — only what's actually missing on a bare macOS install.
    declare -A PKGS=(
        [zsh]=zsh [curl]=curl [git]=git [tmux]=tmux
        [stow]=stow [age]=age [fd]=fd [tree]=tree [ripgrep]=rg
    )
    missing=()
    for pkg in "${!PKGS[@]}"; do
        command -v "${PKGS[$pkg]}" >/dev/null 2>&1 || missing+=("$pkg")
    done
    if (( ${#missing[@]} )); then
        green "Installing missing brew packages: ${missing[*]}"
        brew install "${missing[@]}"
    else
        green "All brew dependencies present"
    fi
fi

# --- mise (toolchain manager) -------------------------------------------------
if ! command -v mise >/dev/null 2>&1; then
    green "Installing mise"
    curl -fsSL https://mise.run | sh
fi
MISE="$(command -v mise || echo "$HOME/.local/bin/mise")"

# --- age key (never auto-generate) --------------------------------------------
# A missing key is non-fatal: provisioning (links, toolchain, editor) still produces a
# working machine, and .zshrc guards secret-loading so the shell comes up fine without
# it. Only the encrypted secrets stay locked until the key is in place.
AGE_KEY="$HOME/.config/sops/age/keys.txt"
if [[ ! -f "$AGE_KEY" ]]; then
    red "No age key found at $AGE_KEY — continuing without it; secrets won't decrypt until it's in place."
    cat <<EOF
To enable secrets later, add your key and re-run (or just restart your shell):

  (a) Import an existing key (preferred if you already have one):
        mkdir -p "$(dirname "$AGE_KEY")"
        cp /path/to/your/keys.txt "$AGE_KEY"

  (b) Generate a NEW key (only if you don't already have one elsewhere):
        mkdir -p "$(dirname "$AGE_KEY")"
        age-keygen -o "$AGE_KEY"
        # then put the printed public key in .sops.yaml and re-encrypt secrets.enc.env
EOF
fi

# --- back up any conflicting real dotfiles ------------------------------------
BACKUP_DIR="$HOME/.dotfiles-backup/$(date +%Y%m%d-%H%M%S)"
backup_if_real() {
    local target="$1"
    if [[ -e "$target" && ! -L "$target" ]]; then
        mkdir -p "$BACKUP_DIR/$(dirname "${target#"$HOME"/}")"
        mv "$target" "$BACKUP_DIR/${target#"$HOME"/}"
        green "Backed up $target -> $BACKUP_DIR/${target#"$HOME"/}"
    fi
}
for f in "$HOME/.zshrc" "$HOME/.zprofile" "$HOME/.tmux.conf" "$HOME/.gitconfig" \
         "$HOME/.claude/settings.json" "$HOME/.agents/writing-guide.md" "$HOME/.config/nvim/init.lua" \
         "$HOME/.config/mise/config.toml" "$HOME/.config/git/ignore" \
         "$HOME/.local/bin/xdg-open"; do
    backup_if_real "$f"
done

# --- link packages ------------------------------------------------------------
# Explicit -d/-t: the repo may live outside $HOME (e.g. ~/Projects/dotfiles), so we
# can't rely on stow's default target (the parent of the stow dir).
green "Linking stow packages"
# --no-folding: never collapse a package dir into a single directory symlink. Without
# it, stow links e.g. ~/.claude -> repo/claude/.claude, so any tool writing into that
# dir (Claude Code's .credentials.json, caches, sessions) writes straight into the repo
# and a re-run can clobber tracked files. With it, stow makes ~/.claude a real dir and
# symlinks only the managed files inside, leaving runtime state in $HOME where it belongs.
# Drop GNU stow's harmless "BUG in find_stowed_path" warnings — triggered when stow
# inspects foreign absolute symlinks at $HOME's top level (e.g. ~/.aws -> /mnt/c/...).
# stow still links correctly; real errors and stow's exit status pass through (only
# stderr is filtered).
# The wsl package holds Windows-host shims (xdg-open, notify-send) that sit ahead
# of /usr/bin on PATH — off WSL (native Linux or macOS) they'd shadow the working
# tools, so stow it only under WSL.
PACKAGES="zsh tmux nvim mise claude agents starship git"
if grep -qiE '(microsoft|wsl)' /proc/version 2>/dev/null; then
    PACKAGES="$PACKAGES wsl"
fi
stow -d "$REPO_DIR" -t "$HOME" --no-folding --restow $PACKAGES \
    2> >(grep -v 'BUG in find_stowed_path?' >&2)

# --- git identity (shared config is stowed; email stays per-machine) ----------
# The stowed ~/.gitconfig includes ~/.gitconfig.local for the per-machine email.
# --includes: a --global-scoped read ignores [include] files unless asked.
if [[ -z "$(git config --global --includes user.email 2>/dev/null || true)" ]]; then
    if [[ -t 0 ]]; then
        read -rp "[bootstrap] Git email for this machine: " git_email || true
        if [[ -n "${git_email:-}" ]]; then
            git config --file "$HOME/.gitconfig.local" user.email "$git_email"
            green "Saved git email to ~/.gitconfig.local"
        fi
    else
        red "Git email unset and no TTY to prompt. Set it with:"
        red "  git config --file ~/.gitconfig.local user.email you@example.com"
    fi
fi

# --- global toolchain ---------------------------------------------------------
green "Installing global toolchain via mise (this can take a while on first run)"
# Trust the (symlinked) global config so a fresh machine doesn't prompt/refuse.
"$MISE" trust "$HOME/.config/mise/config.toml" >/dev/null 2>&1 || true
# Non-fatal: one failing tool (e.g. rust on older glibc) must not abort the rest.
"$MISE" install || red "Some mise tools failed to install; continue, then fix individually with 'mise install <tool>'."

# --- tmux plugin manager ------------------------------------------------------
TPM_DIR="$HOME/.tmux/plugins/tpm"
if [[ ! -d "$TPM_DIR" ]]; then
    green "Installing tmux plugin manager"
    git clone https://github.com/tmux-plugins/tpm "$TPM_DIR"
fi
"$TPM_DIR/bin/install_plugins" || true

# --- neovim: plugins, language servers, treesitter parsers --------------------
# neovim is mise-managed and lazy.nvim self-bootstraps from init.lua, so we just drive
# the headless installs through the mise binary. Each step is best-effort (|| true) so a
# single parser/server failure doesn't abort provisioning; the rest also self-heal on
# first interactive launch (mason-tool-installer run_on_start, treesitter ensure_installed).
green "Syncing neovim plugins (lazy.nvim)"
"$MISE" exec -- nvim --headless "+Lazy! sync" +qa || true
green "Installing language servers (mason)"
# Load the LSP spec so mason-tool-installer runs, and quit on its completion event.
"$MISE" exec -- nvim --headless \
    -c "autocmd User MasonToolsUpdateCompleted quitall" \
    -c "lua require('lazy').load({plugins={'nvim-lspconfig'}})" || true
green "Building treesitter parsers"
# TSUpdateSync only refreshes already-installed parsers, so install the ensure_installed
# set explicitly (read back from the config to avoid duplicating the list here).
"$MISE" exec -- nvim --headless \
    -c "lua require('lazy').load({plugins={'nvim-treesitter'}})" \
    -c "lua vim.cmd('TSInstallSync! '..table.concat(require('nvim-treesitter.configs').get_ensure_installed_parsers(), ' '))" \
    +qa || true

# --- Claude Code --------------------------------------------------------------
# Native installer; auto-updates itself in the background thereafter.
if ! command -v claude >/dev/null 2>&1; then
    green "Installing Claude Code"
    curl -fsSL https://claude.ai/install.sh | bash
fi

green "Done."
green "Next: seed your real secrets with:  sops zsh/.zsh/secrets.enc.env"
