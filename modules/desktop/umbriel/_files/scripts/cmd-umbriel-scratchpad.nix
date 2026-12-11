{
  lib,
  pkgs,
  umbriel,
  pad,
  members,
  ...
}:

# Hyprland-style scratchpads as members of one Umbriel scratchpad. Switching members
# keeps the pad and its backdrop up, so there is no flash between apps.
#   toggle      show the last used member (launching it if needed), or hide the pad
#   hide        hide the pad
#   next|prev   show the next/previous member while the pad is open, launching it if
#               needed, otherwise focus the window to the right/left
pkgs.writeShellScriptBin "cmd-umbriel-scratchpad" ''
  umbriel=${umbriel}/bin/umbriel
  jq=${pkgs.jq}/bin/jq
  pad=${lib.escapeShellArg pad}
  appIds=(${lib.escapeShellArgs (map (m: m.appId) members)})
  cmds=(${lib.escapeShellArgs (map (m: m.cmd) members)})
  count=''${#appIds[@]}
  state="''${XDG_RUNTIME_DIR:-/tmp}/umbriel-scratchpad-last"
  last=$(cat "$state" 2>/dev/null || echo 0)
  [[ $last =~ ^[0-9]+$ ]] && [ "$last" -lt "$count" ] || last=0

  windows=$($umbriel windows --json) || exit 0

  # Index of the member shown in the pad, or nothing when the pad is hidden
  shown() {
    local appId i
    appId=$(echo "$windows" | $jq -r --arg pad "$pad" \
      'map(select(.scratchpad == $pad and .visible)) | first | .app_id // empty')
    [ -n "$appId" ] || return
    for i in "''${!appIds[@]}"; do
      [ "''${appIds[$i]}" = "$appId" ] && echo "$i" && return
    done
    echo 0
  }

  present() {
    echo "$windows" | $jq -e --arg pad "$pad" --arg appId "''${appIds[$1]}" \
      'any(.scratchpad == $pad and .app_id == $appId)' >/dev/null
  }

  # Window rules put the new window in the pad and show it
  launch() {
    echo "$1" > "$state"
    $umbriel msg spawn "''${cmds[$1]}"
  }

  current=$(shown)
  case "$1" in
    toggle)
      if [ -n "$current" ]; then
        $umbriel msg scratchpad-toggle "$pad"
      elif present "$last"; then
        $umbriel msg scratchpad-window-show-next "$pad"
      else
        launch "$last"
      fi
      ;;
    hide)
      [ -n "$current" ] && $umbriel msg scratchpad-toggle "$pad"
      ;;
    next | prev)
      if [ -z "$current" ]; then
        [ "$1" = next ] && dir=right || dir=left
        exec $umbriel msg "window-focus-$dir"
      fi
      [ "$1" = next ] && offset=1 || offset=-1
      target=$(((current + offset + count) % count))
      [ "$target" -eq "$current" ] && exit 0
      if present "$target"; then
        echo "$target" > "$state"
        [ "$1" = next ] && step=next || step=previous
        $umbriel msg "scratchpad-window-show-$step" "$pad"
      else
        # Show one window at a time, so the new member replaces the current one
        $umbriel msg scratchpad-window-show-next "$pad"
        launch "$target"
      fi
      ;;
    *)
      echo "usage: cmd-umbriel-scratchpad toggle|hide|next|prev" >&2
      exit 1
      ;;
  esac
''
