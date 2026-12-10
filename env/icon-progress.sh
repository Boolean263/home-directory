#!/bin/sh
# shellcheck disable=SC3043 # don't warn on `local` since most shells support it
#
# Simple function for setting the progress bar of the taskbar icon
# using ConEmu escape sequences, as from
# <https://conemu.github.io/en/AnsiEscapeCodes.html#ConEmu_specific_OSC>
# since Windows Terminal seems to support them.
# This *only* works in Windows Terminal and similar; there's a DLL
# and whatnot for more direct control.
# (It's been observed to work on the terminal used by `git bash`
# and by mintty.)

icon_progress() {
    local st=1  # state: 0=reset 1=progress 2=error 3=indeterminate 4=paused
    local pr=0  # progress/percentage
    local LC_NUMERIC=C

    # Parse options
    while [ -n "$1" ] && [ "$1" != "${1#-}" ] ; do
        case "$1" in
            -r|--reset)         st=0 ; pr=0 ; shift ;;
            -e|--err*)          st=2        ; shift ;;
            -i|--indeterminate) st=3        ; shift ;;
            -p|--pause*)        st=4        ; shift ;;
        esac
    done
    local cur="${1:-0}"
    local max="${2:-100}"

    # Use `awk` for math if we can, it's a bit cleaner on the shell side
    if command -v awk >/dev/null ; then
        pr=$(awk "BEGIN { printf \"%0.0f\\n\", ($cur / $max)*100 }")
    elif command -v bc >/dev/null ; then
        # `bc` uses "scale" as its full precision, so we need it >0 to calculage
        # properly. But then we need to strip off the decimal part after.
        pr=$(echo "scale=1;($cur/$max)*100" | bc)
        pr="${pr%.*}"
    else
        pr=0
    fi

    if [ "$pr" -gt 0 ] ; then
        printf "\e]9;4;%u;%u\e\\" "$st" "$pr"
    else
        printf "\e]9;4;%u\e\\" "$st"
    fi | tmux_escape
}

# If tmux is running, tell it to pass through this sequence.
# Requires the option 'allow-passthrough' to be either
# 'on' (passthrough only if the pane is visible) or
# 'all' (passthrough unconditionally).
# This may get moved to a different file eventually.
tmux_escape() {
    if [ -n "$TMUX" ] ; then
        printf '\ePtmux;'
        sed -E 's/\x1b/\x1b\x1b/g'
        printf '\e\\'
    else
        cat
    fi
}
