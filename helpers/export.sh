#!/bin/bash
# Turns a rendered frame into a finished file.
#
#   export.sh save FRAME FOLDER NAME FORMAT SIZE   write NAME (png, jpg or webp); never overwrites
#   export.sh text FOLDER NAME                     write stdin as a text file; never overwrites
#   export.sh copy FRAME SIZE                      put the frame on the clipboard as PNG
#
# Prints one JSON object: {"path", "bytes"} or {"error"}. The frame is deleted.

set -u
trim=()
sized() { [[ $1 =~ ^[0-9]{2,5}x[0-9]{2,5}$ ]] && trim=(-crop "$1+0+0" +repage); }
say() {
  # The studio was closed before this finished: say it on the desktop instead.
  if ! kill -0 "$PPID" 2>/dev/null; then tell "$@"; exit 0; fi
  jq -cn --arg k "$1" --arg v "$2" --argjson b "${3:-0}" '{($k): $v, bytes: $b}'
  exit 0
}
tell() {
  local text=$2
  [[ $1 == path ]] && text=${2:+Saved to $2} && text=${text:-Copied. Paste it anywhere}
  command -v notify-send >/dev/null 2>&1 && notify-send -a RiceKit RiceKit "$text"
}

folder() {
  local dir=$1
  # The tilde is what the user typed, matched as text.
  # shellcheck disable=SC2088
  case $dir in
    "") dir="$(xdg-user-dir PICTURES 2>/dev/null)"; [[ -n $dir && $dir != "$HOME" && $dir != "$HOME/" ]] || dir="$HOME/Pictures"; dir="$dir/RiceKit" ;;
    "~") dir=$HOME ;;
    "~/"*) dir="$HOME/${dir#\~/}" ;;
  esac
  [[ $dir == /* ]] || say error "The folder must be a full path."
  mkdir -p -- "$dir" 2>/dev/null && [[ -w $dir ]] || say error "That folder cannot be written to."
  printf '%s' "$dir"
}

# The file is made in a folder only this user can enter, next to where it will
# live, and gets its name in one step once it is complete. That step fails when
# the name is taken, whoever took it and whenever, so nothing is ever replaced.
stage() {
  desk=$(mktemp -d "$1/.ricekit.XXXXXXXX" 2>/dev/null) || say error "That folder cannot be written to."
  made="$desk/file"
}
unstage() { [[ -n ${desk:-} ]] && rm -f -- "$made" && rmdir -- "$desk" 2>/dev/null; }
publish() {
  local dir=$1 name=$2 stem ext n=1
  stem=${name%%.*} ext=${name#*.}
  chmod "$(printf '%o' $((0666 & ~$(umask))))" "$made"
  path="$dir/$name"
  until ln -T -- "$made" "$path" 2>/dev/null; do
    if [[ ! -e $path && ! -L $path ]]; then
      # No hard links on this file system (FAT, some network shares). A rename
      # that refuses to replace is the same single step.
      mv -T --no-copy --update=none-fail -- "$made" "$path" 2>/dev/null && return
      [[ -e $path || -L $path ]] || return 1
    fi
    ((++n > 99)) && return 1
    path="$dir/$stem-$n.$ext"
  done
}

case ${1:-} in
  save)
    frame=$2 format=$5
    sized "${6:-}"
    trap 'rm -f -- "$frame"; unstage' EXIT
    dir=$(folder "$3") || exit
    [[ $dir == /* ]] || { printf '%s' "$dir"; exit 0; }
    [[ $4 == */* ]] && say error "Bad file name."
    stage "$dir"
    ok=1
    if command -v magick >/dev/null 2>&1; then
      case $format in
        png) magick "$frame" "${trim[@]}" -strip -define png:compression-level=3 -define png:compression-filter=5 png:- 2>/dev/null >"$made" ;;
        jpg) magick "$frame" "${trim[@]}" -strip -quality 93 -sampling-factor 4:4:4 jpeg:- 2>/dev/null >"$made" ;;
        webp) magick "$frame" "${trim[@]}" -strip -quality 92 -define webp:method=3 webp:- 2>/dev/null >"$made" ;;
        *) false ;;
      esac || ok=0
    else
      # Without ImageMagick the frame arrives as PNG already.
      [[ $format == png && $(head -c4 "$frame" | tail -c3) == PNG ]] && cat -- "$frame" >"$made" || ok=0
    fi
    if ((ok)) && [[ -s $made ]] && publish "$dir" "$4"; then say path "$path" "$(stat -c %s -- "$path")"; fi
    say error "The picture could not be written. Check the free space in that folder."
    ;;
  text)
    dir=$(folder "$2") || exit
    [[ $dir == /* ]] || { printf '%s' "$dir"; exit 0; }
    [[ $3 == */* ]] && say error "Bad file name."
    trap unstage EXIT
    stage "$dir"
    cat >"$made" && publish "$dir" "$3" || say error "The file could not be written."
    say path "$path" "$(stat -c %s -- "$path")"
    ;;
  copy)
    frame=$2
    sized "${3:-}"
    trap 'rm -f -- "$frame" "$frame.png"' EXIT
    command -v wl-copy >/dev/null 2>&1 || say error "wl-clipboard is missing. Install it to copy pictures."
    if command -v magick >/dev/null 2>&1; then
      magick "$frame" "${trim[@]}" -strip -define png:compression-level=1 "png:$frame.png" 2>/dev/null || say error "The picture could not be prepared."
      wl-copy --type image/png <"$frame.png" >/dev/null 2>&1 || say error "The clipboard did not accept the picture."
    else
      wl-copy --type image/png <"$frame" >/dev/null 2>&1 || say error "The clipboard did not accept the picture."
    fi
    say path ""
    ;;
  *) exit 2 ;;
esac
