#!/bin/bash
# Runs the engine tests headless. Usage: tools/run_tests.sh [res://tests/path …]
# (every path given, each a folder or a file; none: every test)
# GODOT: the Godot 4.7 binary (default: "godot" from PATH).
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
godot="${GODOT:-godot}"
targets=()
for path in "${@:-res://tests}"; do
	targets+=(-a "$path")
done

if [ ! -f "$root/addons/gdUnit4/plugin.cfg" ]; then
	echo "gdUnit4 is missing: run tools/install_gdunit4.sh first." >&2
	exit 1
fi

# Stopped (Ctrl-C, a time limit's alarm…), the launcher stops its Godot too:
# left behind, a Godot whose test never ends runs until someone kills it.
# Godot runs in the background and is waited for, so a signal is handled at
# once instead of when Godot ends; SIGTERM ends Godot even mid-test.
godot_pid=""
stop() {
	[ -z "$godot_pid" ] || kill "$godot_pid" 2> /dev/null || true
	exit "$1"
}
trap 'stop 129' HUP
trap 'stop 130' INT
trap 'stop 142' ALRM
trap 'stop 143' TERM
run_godot() {
	"$godot" "$@" &
	godot_pid=$!
	local result=0
	wait "$godot_pid" || result=$?
	godot_pid=""
	return "$result"
}

# An editor open on this folder imports by itself; a second import would fight it.
editor_open() {
	local pid
	for pid in $(ps -axo pid=,command= | awk '/Godot/ && /--editor/ {print $1}'); do
		[ "$(lsof -a -p "$pid" -d cwd -Fn 2> /dev/null | sed -n 's/^n//p')" = "$root" ] && return 0
		ps -o command= -p "$pid" | grep -q -- "--path $root" && return 0
	done
	return 1
}

if editor_open; then
	echo "An editor is open on this project: it imports, the tests use its state."
else
	run_godot --headless --path "$root" --import > /dev/null 2>&1 || true
fi
# A remote debugger nobody listens to: a script error fails the test instead of
# stopping at the console debugger prompt forever. The output goes through a
# pipe to `tee`, so that Godot itself is the process waited for.
log="$(mktemp)"
pipe="$(mktemp -u)"
mkfifo "$pipe"
trap 'rm -f "$log" "$pipe"' EXIT
tee "$log" < "$pipe" &
tee_pid=$!
status=0
run_godot --headless --path "$root" -s -d --remote-debug tcp://127.0.0.1:0 \
	res://addons/gdUnit4/bin/GdUnitCmdTool.gd \
	"${targets[@]}" -c --ignoreHeadlessMode -- --test > "$pipe" 2>&1 || status=$?
wait "$tee_pid" || true

# Godot only warns about objects left alive at exit: fail on it.
if grep -q "leaked at exit" "$log"; then
	echo "Objects leaked at exit: run Godot with --verbose to name them." >&2
	[ "$status" -ne 0 ] || status=1
fi
exit "$status"
