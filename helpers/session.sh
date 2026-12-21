#!/bin/bash
# Private working files for one RiceKit session: captures in, nothing left behind.
#
#   session.sh start                     sweep old sessions, print a new private folder
#   session.sh grab DIR monitor NAME     capture one monitor
#   session.sh grab DIR all              capture every monitor as one picture
#   session.sh grab DIR region           let the user draw a region
#   session.sh grab DIR clipboard        read an image from the clipboard (only on request)
#   session.sh grab DIR file PATH        import a picture; the original is only read
#   session.sh watch                     print "unlocked", then "locked" or "unknown" and stop once
#                                        that changes; looks every second, and at once for each
#                                        line it reads
#   session.sh hold PICTURE              keep one capture as the next "before" (only on request)
#   session.sh forget                    delete that kept capture
#   session.sh clean DIR                 delete a session folder
#
# A grab goes ahead only when the session is known to be unlocked, before and
# after the picture is taken. Otherwise {"error": "locked"} or {"error": "unknown"}.
# Every command but start, watch and clean prints one JSON object: {"path"} or {"error"}.

set -u
# The lock screen is the shell's own; Hyprland also knows about any other one.
# Only an answer counts: when neither says "false", the state is unknown.
lock_state() {
  local shell compositor
  shell=$(timeout -k 1 1 omarchy-shell lock isLocked </dev/null 2>/dev/null)
  compositor=$(timeout -k 1 1 hyprctl -j locked </dev/null 2>/dev/null | jq -r '.locked' 2>/dev/null)
  if [[ $shell == true || $compositor == true ]]; then echo locked
  elif [[ $shell == false || $compositor == false ]]; then echo unlocked
  else echo unknown; fi
}
if [[ ${1:-} == watch ]]; then
  told=
  while state=$(lock_state); [[ $state == unlocked ]]; do
    [[ $told ]] || echo unlocked
    told=1
    read -rt 1 _
    # A closed input means the studio is gone.
    (($? == 1)) && exit
  done
  echo "$state"
  exit
fi

# slurp reads its standard input to the end, and the shell never closes it.
exec </dev/null
umask 077
base="${XDG_RUNTIME_DIR:-${XDG_CACHE_HOME:-$HOME/.cache}}/ricekit"
state="${XDG_STATE_HOME:-$HOME/.local/state}/ricekit"
max_bytes=$((80 * 1024 * 1024))

say() { jq -cn --arg k "$1" --arg v "$2" '{($k): $v}'; exit 0; }
# Dies with this helper, so a cancelled capture leaves no selector on screen
# and takes no picture later.
bound() { setpriv --pdeathsig TERM -- "$@"; }
need() { command -v "$1" >/dev/null 2>&1 || say error "$2"; }
# Goes on only when the session is known to be unlocked.
unlocked_or_stop() {
  local now
  now=$(lock_state)
  [[ $now == unlocked ]] && return
  [[ -n ${out:-} ]] && rm -f -- "$out"
  say error "$now"
}
is_session() { [[ $1 == "$base"/session.* && $1 != *..* && -d $1 && ! -L $1 ]]; }

# Only ever removes RiceKit's own file names, never a folder's whole contents.
sweep() {
  is_session "$1" || return 1
  rm -f -- "$1"/shot.* "$1"/frame.* "$1"/import
  rmdir -- "$1" 2>/dev/null
}

# Whatever the picture claims to be, decode it as what it is. Re-encoding also
# leaves camera and location metadata behind.
import() {
  local src=$1 out=$2 kind coder
  kind=$(file -b --mime-type -- "$src" 2>/dev/null)
  case $kind in
    image/png) coder=png ;; image/jpeg) coder=jpeg ;; image/webp) coder=webp ;; image/bmp | image/x-ms-bmp) coder=bmp ;;
    *) return 1 ;;
  esac
  magick -limit width 16KP -limit height 16KP -limit memory 1GiB -limit time 20 "$coder:${src}[0]" -auto-orient -resize '7680x7680>' -strip -define png:compression-level=1 "png:$out" 2>/dev/null
}

case ${1:-} in
  start)
    mkdir -p "$base" "$state" && chmod 700 "$base" "$state" || exit 1
    for old in "$base"/session.*; do
      # An export that is still being written cleans up after itself.
      [[ -n $(find "$old" -maxdepth 1 -name 'frame.*' -mmin -0.5 2>/dev/null) ]] || sweep "$old"
    done
    mktemp -d "$base/session.XXXXXXXX"
    ;;
  clean)
    is_session "${2:-}" || exit 1
    # Let an export in progress finish: its helper deletes the frame at the end.
    rm -f -- "$2"/shot.* "$2"/import
    for _ in {1..100}; do compgen -G "$2/frame.*" >/dev/null || break; sleep 0.2; done
    sweep "$2"
    ;;
  hold)
    [[ -r ${2:-} ]] || say error "There is no capture to keep."
    need magick "Install imagemagick to keep a capture."
    mkdir -p "$state" && magick "$2" -define png:compression-level=3 "png:$state/before.tmp" 2>/dev/null && mv -f "$state/before.tmp" "$state/before.png" \
      && say path "$state/before.png" || say error "The capture could not be kept."
    ;;
  forget)
    rm -f -- "$state/before.png"
    say path ""
    ;;
  grab)
    dir=${2:-} mode=${3:-} arg=${4:-}
    is_session "$dir" || say error "The session folder is gone. Close RiceKit and open it again."
    unlocked_or_stop
    out=$(mktemp "$dir/shot.XXXXXXXX")
    case $mode in
      monitor | all | region) need grim "grim is missing. Install it to capture the screen." ;;
    esac
    case $mode in
      monitor)
        if [[ -n $arg ]]; then bound grim -t ppm -o "$arg" "$out" 2>/dev/null; else bound grim -t ppm "$out" 2>/dev/null; fi || say error "The screen could not be captured."
        ;;
      all) bound grim -t ppm "$out" 2>/dev/null || say error "The screens could not be captured." ;;
      region)
        need slurp "slurp is missing. Install it to capture a region."
        bound slurp >"$dir/import" 2>/dev/null
        case $? in 0) ;; 1) say error cancelled ;; *) say error "slurp stopped working. Try again." ;; esac
        area=$(<"$dir/import"); rm -f -- "$dir/import"
        unlocked_or_stop
        sleep 0.08 # let the selection outline leave the screen
        bound grim -t ppm -g "$area" "$out" 2>/dev/null || say error "The region could not be captured."
        ;;
      clipboard)
        need wl-paste "wl-clipboard is missing. Install it to paste a picture."
        need magick "Install imagemagick to import pictures."
        type=$(wl-paste --list-types 2>/dev/null | grep -m1 -E '^image/(png|jpeg|webp|bmp)$') || say error "There is no picture on the clipboard."
        timeout 10 wl-paste --type "$type" 2>/dev/null | head -c "$max_bytes" >"$dir/import"
        import "$dir/import" "$out" || say error "The clipboard picture could not be read."
        rm -f -- "$dir/import"
        ;;
      file)
        need magick "Install imagemagick to import pictures."
        [[ $arg == /* && -f $arg && -r $arg ]] || say error "That file cannot be read."
        (($(stat -Lc %s -- "$arg") <= max_bytes)) || say error "That picture is larger than 80 MB."
        cp -- "$arg" "$dir/import" && import "$dir/import" "$out" || say error "Use a PNG, JPEG, WebP or BMP picture."
        rm -f -- "$dir/import"
        ;;
      *) say error "Unknown capture mode." ;;
    esac
    unlocked_or_stop
    [[ -s $out ]] && say path "$out" || say error "The capture came back empty."
    ;;
  *) exit 2 ;;
esac
