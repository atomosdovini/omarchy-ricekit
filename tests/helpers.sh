#!/bin/bash
# Exercises the helpers inside throwaway folders. Needs imagemagick and jq.
set -u
here=$(cd "$(dirname "$0")/.." && pwd)
work=$(mktemp -d)
export HOME="$work/home" XDG_RUNTIME_DIR="$work/run"
unset XDG_STATE_HOME XDG_CACHE_HOME XDG_CONFIG_HOME
mkdir -p "$HOME" "$XDG_RUNTIME_DIR"
trap 'rm -rf "$work"' EXIT
fails=0
check() { if eval "$2"; then echo "ok   $1"; else echo "FAIL $1"; fails=$((fails + 1)); fi; }
session="$here/helpers/session.sh" export="$here/helpers/export.sh"

dir=$("$session" start)
check "session folder is private" '[[ $(stat -c %a "$dir") == 700 ]]'
magick -size 640x360 gradient:red-blue "$work/a b ☕.png"
out=$("$session" grab "$dir" file "$work/a b ☕.png" | jq -r .path)
check "imports a picture with an awkward name" '[[ $(magick identify -format %wx%h "$out") == 640x360 ]]'
check "import leaves the original alone" '[[ -f "$work/a b ☕.png" ]]'
echo "not a picture" >"$work/fake.png"
check "rejects a text file named .png" '"$session" grab "$dir" file "$work/fake.png" | jq -e .error >/dev/null'
printf '<svg xmlns="http://www.w3.org/2000/svg"><image href="file:///etc/hostname"/></svg>' >"$work/x.png"
check "rejects SVG, which can read other files" '"$session" grab "$dir" file "$work/x.png" | jq -e .error >/dev/null'
check "rejects a folder it did not create" '"$session" grab "$work" file "$work/a b ☕.png" | jq -e .error >/dev/null'
mkdir "$work/decoy"; touch "$work/decoy/shot.1"
"$session" clean "$work/decoy"
check "clean ignores folders that are not sessions" '[[ -f "$work/decoy/shot.1" ]]'
"$session" clean "$dir"
check "clean removes the session" '[[ ! -e $dir ]]'
old=$("$session" start); touch -d "1 hour ago" "$old/shot.x" "$old/frame.y"; new=$("$session" start)
check "start sweeps a crashed session" '[[ ! -e $old && -d $new ]]'

frame() { magick -size 320x180 gradient:red-blue "ppm:$work/frame.ppm"; }
frame; p=$("$export" save "$work/frame.ppm" "$work/out ☕" ricekit-a.png png | jq -r .path)
check "saves PNG at the exact size" '[[ $(magick identify -format "%m %wx%h" "$p") == "PNG 320x180" ]]'
check "deletes the frame" '[[ ! -e "$work/frame.ppm" ]]'
frame; r=$("$export" save "$work/frame.ppm" "$work/out ☕" trim.png png 318x178 | jq -r .path)
check "trims to the exact size asked for" '[[ $(magick identify -format "%wx%h %g" "$r") == "318x178 318x178+0+0" ]]'
sum=$(md5sum <"$p"); frame; q=$("$export" save "$work/frame.ppm" "$work/out ☕" ricekit-a.png png | jq -r .path)
check "never overwrites" '[[ $q != "$p" && $(md5sum <"$p") == "$sum" ]]'
for f in jpg webp; do frame; p=$("$export" save "$work/frame.ppm" "" "b.$f" $f | jq -r .path); check "saves $f in Pictures/RiceKit" '[[ -s $p && $p == "$HOME/Pictures/RiceKit/b."* ]]'; done
frame; check "reports a folder it cannot use" '"$export" save "$work/frame.ppm" /proc/nope a.png png | jq -e .error >/dev/null'
frame; check "refuses a name with a slash" '"$export" save "$work/frame.ppm" "$work" ../a.png png | jq -e .error >/dev/null'
echo '{}' | "$export" text "$work/out ☕" s.ricekit.json >/dev/null; p=$(echo '{}' | "$export" text "$work/out ☕" s.ricekit.json | jq -r .path)
check "text files get a free name too" '[[ $p == */s-2.ricekit.json ]]'
check "detector works without a desktop" 'env -u HYPRLAND_INSTANCE_SIGNATURE PATH=/usr/bin "$here/helpers/detect.sh" | jq -e "type == \"object\"" >/dev/null'

# The studio is gone half way through an export: the file still arrives, the
# desktop is told, and the private folder goes. notify-send is a stand-in.
mkdir "$work/bin"; printf '#!/bin/bash\necho "$*" >>"%s/notes"\n' "$work" >"$work/bin/notify-send"; chmod +x "$work/bin/notify-send"
dir=$("$session" start); touch "$dir/shot.1"
magick -size 3840x2160 plasma:red-blue "ppm:$dir/frame.1.ppm"
PATH="$work/bin:$PATH" setsid -f -w "$export" save "$dir/frame.1.ppm" "$work/late" late.png png >/dev/null & studio=$!
sleep 0.05; kill -9 $studio; wait $studio 2>/dev/null
other=$("$session" start)
check "a new session leaves a running export alone" '[[ -e "$dir/frame.1.ppm" && $other != "$dir" ]]'
"$session" clean "$dir"; sleep 0.2
check "an export outlives the studio" '[[ $(magick identify -format %wx%h "$work/late/late.png") == 3840x2160 ]]'
check "and says so on the desktop" 'grep -q "Saved to .*late.png" "$work/notes"'
check "and leaves nothing behind" '[[ ! -e $dir ]]'
exit $((fails > 0))
