#!/bin/sh
# Records a catalog preview at 100x30 (hub/RECORDING.md), the program as av
# starts it. cacafire burns on its own; cacademo gets n through tmux every
# few seconds, so the preview walks through its effects and transitions.
# Ended by SIGTERM, then capped at 20 fps (FPS=15 for cacafire and 12 for cacademo: their every cell changes every frame). Needs tmux, asciinema 3 and uv
# (for pyte).
#
#   asciiverse/record-preview.sh cacafire out/cacafire asciiverse/cacafire.cast [seconds]
#   asciiverse/record-preview.sh cacademo out/cacademo asciiverse/cacademo.cast [seconds]
set -eu
id=$1
binary=$(cd "$(dirname "$2")" && pwd)/$(basename "$2")
out=$(pwd)/$3
seconds=${4:-30}
here=$(cd "$(dirname "$0")" && pwd)
home=$(mktemp -d)
session=$id-preview-$$
tmux="tmux -L $session"
trap '$tmux kill-server 2>/dev/null; rm -rf "$home"' EXIT
mkdir "$home/bin" && cp "$binary" "$home/bin/$id"
cd "$home"  # nothing in the recording names a local path
$tmux new-session -d -s "$session" -x 100 -y 30 -c "$home" \
  "HOME='$home' PATH='$home/bin:$PATH' TERM=xterm-256color COLORTERM=truecolor LANG=C.UTF-8 \
   asciinema rec --overwrite -q --window-size 100x30 --idle-time-limit 2 \
   --capture-env TERM,COLORTERM,LANG --title $id \
   --command 'timeout --foreground -s TERM $seconds $id' '$home/raw.cast'"
if [ "$id" = cacademo ]; then
  sleep 8
  while $tmux has-session -t "$session" 2>/dev/null; do
    $tmux send-keys -t "$session" n 2>/dev/null || true
    sleep 6
  done
fi
while $tmux has-session -t "$session" 2>/dev/null; do sleep 0.5; done  # asciinema ends with the timeout
sleep 1
uv run -q --with pyte python -I "$here/cast-cap-fps.py" "$home/raw.cast" "$out" "${FPS:-20}"
ls -la "$out"
