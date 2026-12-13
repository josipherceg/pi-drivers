#!/usr/bin/env bash
# Edit on the Mac, build and run on the Pi.
#
#   scripts/pi.sh sync                    copy changed files to the Pi
#   scripts/pi.sh build [module]          sync + make on the Pi (all modules, or one)
#   scripts/pi.sh load <module> [args]    sudo insmod <module>.ko [args], then show the kernel log
#   scripts/pi.sh unload <module>         sudo rmmod <module>
#   scripts/pi.sh reload <module> [args]  build + unload + load
#   scripts/pi.sh info <module>           modinfo of the built .ko
#   scripts/pi.sh log                     follow the kernel log (Ctrl+C stops)
#   scripts/pi.sh clean                   make clean on the Pi
#   scripts/pi.sh shell                   SSH into the project folder on the Pi
#
# Settings (environment variables): PI_HOST (default: pie, from ~/.ssh/config),
# REMOTE_DIR (default: pi-drivers, relative to the home folder on the Pi).
set -euo pipefail

PI_HOST="${PI_HOST:-pie}"
REMOTE_DIR="${REMOTE_DIR:-pi-drivers}"
LOCAL_DIR="$(cd "$(dirname "$0")/.." && pwd)"
PROJECT_NAME="$(basename "$LOCAL_DIR")"

die() { echo "pi.sh: $*" >&2; exit 1; }

# /usr/sbin holds lsmod, modinfo, insmod; it isn't on the PATH of non-interactive SSH commands.
REMOTE_ENV='export PATH="$PATH:/usr/sbin:/sbin"'

remote() { ssh "$PI_HOST" "$REMOTE_ENV; cd $REMOTE_DIR && $*"; }

# Same, with a terminal, so sudo on the Pi can ask for the password (insmod/rmmod need root).
# sudo then remembers it for a few minutes.
remote_tty() { ssh -t "$PI_HOST" "$REMOTE_ENV; cd $REMOTE_DIR && $*"; }

module_arg() {
    local m="${1:-}"
    [[ -n "$m" ]] || die "missing module name (e.g. hello)"
    m="${m%/}"
    [[ -f "$LOCAL_DIR/$m/Makefile" ]] || die "no module folder '$m' (needs $m/Makefile)"
    echo "$m"
}

# Turn the Pi's compiler messages into Mac paths, so VS Code can open them:
#   hello.c:12:5: error: ...                          -> <project>/hello/hello.c:12:5: error: ...
#   /usr/src/linux-headers-*-common-rpi/include/...   -> <project>/.pi-headers/common/include/...
rewrite_paths() {
    awk -v local="$LOCAL_DIR" -v proj="$PROJECT_NAME" '
        match($0, "Entering directory .[^ ]*/" proj "/[^/'\''’]+") {
            d = substr($0, RSTART, RLENGTH); sub(".*/", "", d); cur = d
        }
        {
            gsub(/\/usr\/src\/linux-headers-[^\/]*-common-rpi/, local "/.pi-headers/common")
            gsub(/\/usr\/src\/linux-headers-[^\/]*-rpi-v6/, local "/.pi-headers/v6")
            if (cur != "" && match($0, /^[A-Za-z0-9_.\/-]+\.[ch]:[0-9]+:/) && substr($0, 1, 1) != "/")
                $0 = local "/" cur "/" $0
            print
        }'
}

cmd_sync() {
    ssh "$PI_HOST" "mkdir -p $REMOTE_DIR"
    rsync -az --delete --exclude-from="$LOCAL_DIR/.rsyncignore" "$LOCAL_DIR/" "$PI_HOST:$REMOTE_DIR/"
    echo "synced → $PI_HOST:~/$REMOTE_DIR"
}

cmd_build() {
    cmd_sync
    local target=""
    [[ $# -gt 0 ]] && target="$(module_arg "$1")"
    # -w prints "Entering directory" lines, which rewrite_paths needs.
    remote "make -w $target 2>&1" | rewrite_paths
}

cmd_load() {
    local m; m="$(module_arg "${1:-}")"; shift
    remote_tty "sudo insmod $m/$m.ko $* && lsmod | grep -w '^$m' && dmesg | tail -5"
}

cmd_unload() {
    local m; m="$(module_arg "${1:-}")"
    if remote "lsmod | grep -qw '^$m'"; then
        remote_tty "sudo rmmod $m && dmesg | tail -3"
    else
        echo "$m is not loaded"
    fi
}

cmd_reload() {
    local m; m="$(module_arg "${1:-}")"; shift
    cmd_build "$m"
    cmd_unload "$m"
    cmd_load "$m" "$@"
}

cmd_info()  { local m; m="$(module_arg "${1:-}")"; remote "modinfo $m/$m.ko"; }
cmd_log()   { ssh -t "$PI_HOST" "dmesg -w --color=always"; }   # dmesg needs no sudo on this Pi
cmd_clean() { remote "make clean"; }
cmd_shell() { ssh -t "$PI_HOST" "cd $REMOTE_DIR && exec \$SHELL -l"; }

[[ $# -gt 0 ]] || { sed -n '2,14p' "$0" | sed 's/^# \{0,1\}//'; exit 1; }
cmd="$1"; shift
case "$cmd" in
    sync|build|load|unload|reload|info|log|clean|shell) "cmd_$cmd" "$@" ;;
    *) die "unknown command '$cmd' (run without arguments for help)" ;;
esac
