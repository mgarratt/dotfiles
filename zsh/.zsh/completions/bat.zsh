#!/bin/zsh
if has bat; then
    export PAGER="bat"
    export MANPAGER="sh -c 'col -bx | bat -l man -p'"
    export MANROFFOPT="-c"

    # Render markdown with glow, paged through $PAGER (bat) instead of glow's own
    # pager, so up/down don't reset scroll position; everything else still goes
    # through bat directly.
    if has glow; then
        bat() {
            if [[ "$1" == *.md ]]; then
                glow -p "$@"
            else
                command bat "$@"
            fi
        }
    fi
fi
