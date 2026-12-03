#!/usr/bin/env bash
# Brave profile picker (bound to ALT+SUPER+P in custom/keybinds.lua).
#
# Lists every valid profile from Brave's "Local State"; profiles that already
# have a live browser instance (detected via fds the running brave processes
# hold open inside each profile directory) are tagged "[open]" but still
# selectable — picking one opens a new window in that profile.
set -euo pipefail

BRAVE_DIR="$HOME/.config/BraveSoftware/Brave-Browser"
LOCAL_STATE="$BRAVE_DIR/Local State"

# XDG_DATA_DIRS bloat guard. hyprland/env.lua used to prepend its entries on
# every config reload, so the variable inherited from Hyprland could hold the
# same few dirs ~400 times (1,575 entries on 2026-12-01). fuzzel walks every
# icons/ dir in XDG_DATA_DIRS in a helper thread; against the 1024-fd cap
# Hyprland gives exec'd children that scan stalls for 30-45s, and fuzzel's
# exit path waits on it the whole time while its layer surface keeps the
# exclusive keyboard grab, so nothing else can be focused. The env.lua fix
# removes the source; this keeps the picker safe should the variable bloat again.
if [ -n "${XDG_DATA_DIRS:-}" ]; then
	_dedupe="" _seen="|"
	IFS=: read -r -a _parts <<<"$XDG_DATA_DIRS"
	for _d in "${_parts[@]}"; do
		if [ -n "$_d" ] && [[ "$_seen" != *"|$_d|"* ]]; then
			_seen+="$_d|"
			_dedupe+="${_dedupe:+:}$_d"
		fi
	done
	export XDG_DATA_DIRS="$_dedupe"
fi

# Per-stage timing log (diagnoses slow openings): appends epoch-timestamped
# stage marks to ~/.cache/brave-profile-picker.log. BRAVE_PICKER_LOG=0 disables.
LOG="${BRAVE_PICKER_LOG-1}"
[ "$LOG" = "1" ] && LOG="$HOME/.cache/brave-profile-picker.log"
_log() { [ -n "$LOG" ] && printf '%s %s\n' "${EPOCHREALTIME}" "$*" >>"$LOG" || true; }

# fuzzel wrapper: with BRAVE_PICKER_TRACE=1 also keep fuzzel's Wayland trace
# (everything the compositor sends it: key events, focus enter/leave, close).
run_fuzzel() {
	if [ "${BRAVE_PICKER_TRACE:-0}" = "1" ]; then
		printf '\n=== fuzzel start %s ===\n' "${EPOCHREALTIME}" >>"$HOME/.cache/brave-profile-picker.fuzzel.log"
		WAYLAND_DEBUG=1 fuzzel --match-mode fzf --dmenu --prompt='brave profile ❯ ' 2>>"$HOME/.cache/brave-profile-picker.fuzzel.log" || true
	else
		fuzzel --match-mode fzf --dmenu --prompt='brave profile ❯ ' || true
	fi
}

# Profiles with a running instance: any brave process holding fds into the dir.
running_profiles() {
	local p
	for p in $(pgrep -x brave 2>/dev/null); do
		ls -l "/proc/$p/fd" 2>/dev/null || true
	done | grep -oE "Brave-Browser/[^/]+/" \
		| sed -e 's|^Brave-Browser/||' -e 's|/$||' | sort -u
}

_log start
running="$(running_profiles || true)"
_log "running_profiles done (brave pids: $(pgrep -x brave 2>/dev/null | wc -l); open profiles: $(printf '%s\n' "$running" | grep -c .); xdg entries: ${XDG_DATA_DIRS:+$(tr ':' '\n' <<<"$XDG_DATA_DIRS" | grep -c .)})"
# The list is built BEFORE fuzzel starts so each stage can be timed, and so the
# launcher never appears (and takes the keyboard) until it is ready. An empty
# list still hits fuzzel's exit-immediately-if-empty, exactly as before.
list="$(
	printf '%s\n' "$running" | python3 -c '
import json, os, sys
state = json.load(open(sys.argv[1]))
running = set(l for l in sys.stdin.read().splitlines() if l.strip())
base = sys.argv[2]
lines = []
for d, info in state["profile"]["info_cache"].items():
    # ghost/corrupt registry entries: skip keys that would break menu lines
    # or that point at a directory missing from disk
    if "\n" in d or "/" in d or not os.path.isdir(os.path.join(base, d)):
        continue
    name = (info.get("name") or d).strip() or d
    name = " ".join(name.split())  # collapse stray whitespace/control chars
    tag = " [open]" if d in running else ""
    lines.append(f"{name}{tag} ({d})")
for line in sorted(lines, key=str.casefold):
    print(line)
' "$LOCAL_STATE" "$BRAVE_DIR" || true
)"
_log "profile list ready ($(printf '%s\n' "$list" | grep -c .) entries)"
if [ -n "$list" ]; then
	sel="$(printf '%s\n' "$list" | run_fuzzel)"
else
	sel="$(run_fuzzel </dev/null)"
fi
_log "fuzzel exited (sel='${sel}')"
[ -n "$sel" ] || exit 0

dir="$(sed -n 's/^.* (\(.*\))$/\1/p' <<<"$sel" | head -1)"
# unparseable selection: bail rather than launch with an empty
# --profile-directory (which drops brave on the profile-chooser screen)
[ -n "$dir" ] || exit 1
_log "launch $dir"
exec brave --remote-debugging-port=9222 "--profile-directory=$dir"
