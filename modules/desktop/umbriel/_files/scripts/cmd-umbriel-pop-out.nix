{ pkgs, umbriel, ... }:

# Pop the focused window out (float, about 1300x900 on a 1080p-class screen, center, pin) or put it back.
pkgs.writeShellScriptBin "cmd-umbriel-pop-out" ''
  umbriel=${umbriel}/bin/umbriel
  jq=${pkgs.jq}/bin/jq

  window=$($umbriel focused-window --json) || exit 0
  if [ "$(echo "$window" | $jq -r .pinned)" = true ]; then
    $umbriel msg window-toggle-pinned
    if [ "$($umbriel focused-window --json | $jq -r .floating)" = true ]; then
      $umbriel msg window-toggle-floating
    fi
  else
    if [ "$(echo "$window" | $jq -r .floating)" != true ]; then
      $umbriel msg window-toggle-floating
    fi
    $umbriel msg window-set-primary-extent 0.68
    $umbriel msg window-set-secondary-extent 0.7
    $umbriel msg window-center
    $umbriel msg window-toggle-pinned
  fi
''
