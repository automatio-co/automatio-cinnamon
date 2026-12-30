#!/usr/bin/env bash
# The action in a real Nemo under Xvfb, with real zenity, against a fake API.
# Screenshots land in shots/.
set -eu
export GSK_RENDERER=cairo GDK_BACKEND=x11 NO_AT_BRIDGE=1
root=$(cd "$(dirname "$0")/.." && pwd)
u=ask-automatio@automatio-co
actions="$HOME/.local/share/nemo/actions"
mkdir -p "$actions" "$root/shots" "$HOME/nemo-test"
cp -r "$root/$u/files/$u" "$actions/"
sed 's/^_//' "$root/$u/$u.nemo_action.in" > "$actions/$u.nemo_action"
sed -i 's#https://automatio.ai/api/v1#http://127.0.0.1:8765/api/v1#' "$actions/$u/ask-automatio.py"
echo "meeting notes: send the report on Friday" > "$HOME/nemo-test/notes.txt"

python3 "$root/test/fake.py" 2> "$root/shots/api.log" & 
openbox > /dev/null 2>&1 &
sleep 2
nemo --no-desktop "$HOME/nemo-test" > "$root/shots/nemo.log" 2>&1 &
sleep 8

shot() { sleep "${2:-2}"; import -window root "$root/shots/$1.png"; }
window() { xdotool search --sync --name "$1" | head -1; }

xdotool search --sync --name nemo-test windowactivate
sleep 1
xdotool key ctrl+a
sleep 1
xdotool key shift+F10
shot 1-menu
xdotool mousemove 765 468
sleep 1
shot 1b-hover 0
xdotool click 1
sleep 3
timeout 60 xdotool search --sync --onlyvisible --name "^Ask Automatio$" > /dev/null || echo "no window"
shot 2-question 5
# Waits for the next dialog, brings it to the front and clicks its right-hand button.
dialog() {
  local id
  sleep 3
  id=$(timeout 60 xdotool search --sync --onlyvisible --name "^Ask Automatio$" | head -1)
  xdotool windowactivate --sync "$id" windowraise "$id" || true
  sleep 4
  xdotool getwindowgeometry "$id" || true
}
ok() {
  local X Y WIDTH HEIGHT WINDOW SCREEN
  eval "$(xdotool getwindowgeometry --shell "$(xdotool getactivewindow)")"
  xdotool mousemove $((X + WIDTH * 3 / 4)) $((Y + HEIGHT - 28)); sleep 1; xdotool click 1
}
ok
dialog
shot 3-key 1
pgrep -af "ask-automatio|zenity" || echo "no process"
xdotool type --delay 50 good-key; sleep 1; ok
shot 4-working 2
for _ in $(seq 60); do pgrep -f "zenity.*--text-info" > /dev/null && break; sleep 1; done
dialog
shot 5-answer 1
pgrep -af "ask-automatio|zenity" || echo "no process"
cat "$root/shots/api.log"
test "$(cat "$HOME/.config/automatio/key")" = good-key
test "$(stat -c %a "$HOME/.config/automatio/key")" = 600
grep -q "GET /api/v1/agent/j1" "$root/shots/api.log"
