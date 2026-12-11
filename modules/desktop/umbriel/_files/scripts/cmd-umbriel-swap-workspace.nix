{ pkgs, umbriel, ... }:

# Swap the active numbered workspace's windows with the one above (-1) or below (+1)
# and follow them, like Hyprland's Mod+Alt+Page_Up/Down. Names stay in place.
pkgs.writeShellScriptBin "cmd-umbriel-swap-workspace" ''
  umbriel=${umbriel}/bin/umbriel
  jq=${pkgs.jq}/bin/jq
  max=9

  workspaces=$($umbriel workspaces --json) || exit 0
  current=$(echo "$workspaces" | $jq -r 'map(select(.focused)) | first | .name // empty')
  case "$current" in
    "" | *[!0-9]*) exit 0 ;;
  esac
  target=$((current + $1))
  [ "$target" -ge 1 ] && [ "$target" -le "$max" ] || exit 0

  if echo "$workspaces" | $jq -e --arg t "$target" 'any(.name == $t)' >/dev/null; then
    $umbriel msg workspace-swap "$target"
    $umbriel msg workspace-switch "$target"
  else
    # No neighbour yet: move every window there instead
    $umbriel msg workspace-switch "$target" --create
    $umbriel msg workspace-swap "$current"
  fi
''
