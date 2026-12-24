# Start the desktop after logging in on the first console.
if [ -z "${DISPLAY:-}" ] && [ "$(tty)" = /dev/tty1 ] && [ "$(id -u)" != 0 ]; then
    if [ -z "${XDG_RUNTIME_DIR:-}" ]; then
        export XDG_RUNTIME_DIR="/tmp/runtime-$(id -u)"
        mkdir -m 700 -p "$XDG_RUNTIME_DIR"
    fi
    exec startx /usr/local/bin/vdesk-session
fi
