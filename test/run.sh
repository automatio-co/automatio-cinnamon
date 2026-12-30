#!/usr/bin/env bash
# The action in a real Nemo under Xvfb, with real zenity, against a fake API.
# Screenshots land in shots/.
set -eu
root=$(cd "$(dirname "$0")/.." && pwd)
u=ask-automatio@automatio-co
actions="$HOME/.local/share/nemo/actions"
mkdir -p "$actions" "$root/shots" "$HOME/work"
cp -r "$root/$u/files/$u" "$actions/"
sed 's/^_//' "$root/$u/$u.nemo_action.in" > "$actions/$u.nemo_action"
sed -i 's#https://automatio.ai/api/v1#http://127.0.0.1:8765/api/v1#' "$actions/$u/ask-automatio.py"
echo "meeting notes: send the report on Friday" > "$HOME/work/notes.txt"

python3 "$root/test/fake.py" 2> "$root/shots/api.log" & 
openbox > /dev/null 2>&1 &
sleep 2
nemo --no-desktop "$HOME/work" > "$root/shots/nemo.log" 2>&1 &
sleep 8

shot() { sleep "${2:-2}"; import -window root "$root/shots/$1.png"; }
window() { xdotool search --sync --name "$1" | head -1; }

xdotool search --sync --name work windowactivate
sleep 1
xdotool key ctrl+a
sleep 1
xdotool key shift+F10
shot 1-menu
# Walk up from the end of the menu until the action's window appears.
for n in $(seq 1 12); do
  xdotool key Escape; sleep 0.5; xdotool key shift+F10; sleep 1
  for _ in $(seq 1 "$n"); do xdotool key Down; done
  shot "pick-$n" 0.5
  xdotool key Return; sleep 2
  if xdotool search --name '^Ask Automatio$' > /dev/null; then echo "action found after $n"; break; fi
  xdotool key Escape; sleep 0.5
  xdotool search --name work windowactivate >/dev/null 2>&1 || true
done
shot 2-question
xdotool key Return
shot 3-key
xdotool type good-key; xdotool key Return
shot 4-working 1
shot 5-answer 14
cat "$root/shots/api.log"
test "$(cat "$HOME/.config/automatio/key")" = good-key
test "$(stat -c %a "$HOME/.config/automatio/key")" = 600
grep -q "GET /api/v1/agent/j1" "$root/shots/api.log"
