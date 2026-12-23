#!/bin/zsh

export EDITOR="nvim"
export PAGER="less"
export LESS="-R"

export PATH="${HOME}/bin:${HOME}/.local/bin:${PATH}"

# WSLg provides a Wayland socket but doesn't always export it; GUI apps then fall back to X11.
[[ -S /mnt/wslg/runtime-dir/wayland-0 ]] && export WAYLAND_DISPLAY="${WAYLAND_DISPLAY:-wayland-0}"
