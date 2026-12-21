#!/bin/bash
# Reports what this desktop looks like as one JSON object, for RiceKit.
#
# Read-only and offline. It reports no hostname, user name, address, window
# title or path other than the wallpaper's, which RiceKit reads for backgrounds
# and never prints. A tool that is missing leaves its field empty.
#
# usage: detect.sh [monitor-name]

set -u
export LC_ALL=C.UTF-8

monitor=${1:-}
state="$HOME/.local/state/omarchy/current"
have() { command -v "$1" >/dev/null 2>&1; }
ask() { have "$1" && timeout 2 "$@" 2>/dev/null </dev/null | head -n1; }
json() { local out; out=$(timeout 2 "$@" 2>/dev/null </dev/null); jq -e . >/dev/null 2>&1 <<<"$out" && printf '%s' "$out" || printf 'null'; }

if ! have jq; then
  echo '{"error":"jq"}'
  exit 0
fi

work=$(mktemp -d "${XDG_RUNTIME_DIR:-/tmp}/ricekit-detect.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT

# Each probe is a few milliseconds, but there are many: run them side by side.
( ask omarchy-version >"$work/version" ) &
( ask omarchy-default-terminal >"$work/terminal" ) &
( ask omarchy-default-browser >"$work/browser" ) &
( ask omarchy-default-editor >"$work/editor" ) &
( ask fc-match monospace -f '%{family}\n' | cut -d, -f1 >"$work/font" ) &
( ask xdg-mime query default inode/directory >"$work/files" ) &
( ask gsettings get org.gnome.desktop.interface icon-theme | tr -d "'" >"$work/icons" ) &
( ask gsettings get org.gnome.desktop.interface cursor-theme | tr -d "'" >"$work/cursor" ) &
( have lspci && timeout 2 lspci 2>/dev/null | grep -E 'VGA|3D controller' | head -n1 | sed -E 's/^[^:]*:[^:]*: //; s/ \(rev.*//; s/.*\[([^]]+)\][^[]*$/\1/' >"$work/gpu" ) &
( json omarchy-plugin-catalog >"$work/catalog" ) &
( if have hyprctl; then
    json hyprctl -j version >"$work/wm"
    json hyprctl -j monitors >"$work/monitors"
    json hyprctl -j layers >"$work/layers"
    # Titles are dropped here, before anything is written down.
    json hyprctl -j clients | jq -c 'if type == "array" then map({class, at, size, hidden, workspace, monitor}) else null end' >"$work/clients"
    for o in general:gaps_in general:gaps_out general:border_size decoration:rounding; do json hyprctl -j getoption "$o"; echo; done >"$work/options"
  fi ) &
wait

for f in catalog wm monitors layers clients options; do [[ -s $work/$f ]] || echo null >"$work/$f"; done

# The git remote of each plugin and of a user-installed theme. RiceKit treats
# these as unverified until the user asks it to check them.
origins='{}'
for dir in "$HOME"/.config/omarchy/plugins/*/; do
  [[ -e $dir/.git ]] || continue
  url=$(git -C "$dir" config --get remote.origin.url 2>/dev/null) || continue
  origins=$(jq -c --arg id "$(basename "$dir")" --arg url "$url" '. + {($id): $url}' <<<"$origins")
done
theme=$(cat "$state/theme.name" 2>/dev/null)
themeOrigin=""
if [[ -n $theme && -e $HOME/.config/omarchy/themes/$theme/.git ]]; then
  themeOrigin=$(git -C "$HOME/.config/omarchy/themes/$theme" config --get remote.origin.url 2>/dev/null)
fi

config="$HOME/.config/omarchy/shell.json"
[[ -r $config ]] && jq -e . "$config" >/dev/null 2>&1 || config=/dev/null
line() { head -n1 "$work/$1" 2>/dev/null; }

jq -n \
  --arg monitor "$monitor" \
  --arg theme "$theme" --arg themeOrigin "$themeOrigin" \
  --arg colors "$(head -c 20000 "$state/theme/colors.toml" 2>/dev/null)" \
  --arg wallpaper "$([[ -f $state/background ]] && readlink -f "$state/background")" \
  --arg omarchyVersion "$(line version)" --arg terminal "$(line terminal)" --arg browser "$(line browser)" \
  --arg editor "$(line editor)" --arg font "$(line font)" --arg files "$(line files)" \
  --arg icons "$(line icons)" --arg cursor "$(line cursor)" --arg gpu "$(line gpu)" \
  --arg shell "$(getent passwd "$(id -u)" 2>/dev/null | cut -d: -f7)" \
  --arg cpu "$(sed -n 's/^model name[^:]*: //p' /proc/cpuinfo 2>/dev/null | head -n1)" \
  --arg memoryKb "$(awk '/^MemTotal/ {print $2}' /proc/meminfo 2>/dev/null)" \
  --arg kernel "$(uname -r)" \
  --argjson origins "$origins" \
  --slurpfile catalog "$work/catalog" --slurpfile wm "$work/wm" --slurpfile monitors "$work/monitors" \
  --slurpfile layers "$work/layers" --slurpfile clients "$work/clients" --slurpfile options "$work/options" \
  --slurpfile config "$config" '
  def css: (.css // "") | tostring | split(" ")[0];
  ($catalog[0] // []) as $all
  | (($config[0] // {}).bar // {}) as $bar
  | ($bar.id // "omarchy.bar") as $barId
  | ([$bar.layout? // {} | .. | objects | .id? // empty] + [$bar.layout? // {} | .. | strings]) as $placed
  | (($config[0] // {}).plugins // []) as $listed
  | (($config[0] // {}).disabledPlugins // []) as $off
  | (($monitors[0] // []) | (map(select(.name == $monitor)) + map(select(.focused)))[0]) as $m
  | {
      theme: $theme, themeOrigin: $themeOrigin, colors: $colors, wallpaper: $wallpaper,
      omarchyVersion: $omarchyVersion, terminal: $terminal, browser: $browser, editor: $editor,
      font: $font, files: $files, icons: $icons, cursor: $cursor, shell: $shell,
      cpu: $cpu, gpu: $gpu, memoryKb: ($memoryKb | tonumber? // null), kernel: $kernel,
      wm: ($wm[0].version? // $wm[0].tag? // null),
      gapsIn: ($options[0]? | if . then css else null end), gapsOut: ($options[1]? | if . then css else null end),
      border: $options[2]?.int?, rounding: $options[3]?.int?,
      barName: (if $barId == "omarchy.bar" then "Omarchy bar" else ([$all[] | select(.id == $barId) | .name][0] // null) end),
      width: $m.width?, height: $m.height?, hz: $m.refreshRate?,
      monitor: (if $m then {
          name: $m.name, x: $m.x, y: $m.y,
          w: ((if ($m.transform % 2) == 1 then $m.height else $m.width end) / $m.scale),
          h: ((if ($m.transform % 2) == 1 then $m.width else $m.height end) / $m.scale)
        } else null end),
      layers: (if $m then [($layers[0] // {})[$m.name]?.levels? // {} | .[] | .[] | {x, y, w, h, namespace}] else [] end),
      windows: (if $m then [($clients[0] // [])[]
          | select(.workspace.id == $m.activeWorkspace.id or (.pinned and .monitor == $m.id) or .workspace.id == $m.specialWorkspace.id)
          | select(.hidden | not) | {class, x: .at[0], y: .at[1], w: .size[0], h: .size[1]}] else [] end),
      plugins: [$all[] | select(.firstParty | not) | . as $p | {
          id, name, description, kinds, category: .barWidget?.category?,
          origin: ($origins[$p.id] // ""), manifestPath }]
    }
  | .barId = $barId | .placed = $placed | .listed = $listed | .off = $off' >"$work/report" || { echo '{"error":"report"}'; exit 0; }

# The catalogue leaves out versions, authors and repositories; the manifests have them.
extra=$(jq -r '.plugins[].manifestPath // empty' "$work/report" | while IFS= read -r path; do
  [[ -r $path ]] && jq -c '{id, version, author: (.author | if type == "object" then .name else . end), repository: (.repository | if type == "object" then .url else . end)}' "$path" 2>/dev/null
done | jq -cs 'map({(.id): .}) | add // {}')
state_of=$(have omarchy-plugin-list && timeout 3 omarchy-plugin-list --json 2>/dev/null </dev/null | jq -c '[.. | objects | select(.id? and (.enabled? != null)) | {(.id): .enabled}] | add // {}' 2>/dev/null)
jq -c --argjson extra "${extra:-{\}}" --argjson states "${state_of:-{\}}" '
  . as $r
  | .plugins |= map(. + ($extra[.id] // {}) | .id as $id
      | .enabled = ($states[$id] // (($r.placed | index($id)) != null or $id == $r.barId or ($r.listed | any(. == $id or .id? == $id))))
      | del(.manifestPath))
  | del(.placed, .listed, .off)' "$work/report"
