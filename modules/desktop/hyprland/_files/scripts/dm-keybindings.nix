{ pkgs, ... }:

pkgs.writeShellScriptBin "dm-keybindings" ''
    #!/bin/bash

    # A script to display Hyprland keybindings defined in your configuration
    # using rofi for an interactive search menu.

    # Fetch dynamic keybindings from Hyprland
    #
    # Also do some pre-processing:
    # - Remove uwsm prefix
    # - Map numeric modifier key mask to a textual rendition
    # - Output comma-separated values that the parser can understand
    dynamic_bindings() {
      hyprctl -j binds | \
        jq -r '.[] | {modmask, key, keycode, description, dispatcher, arg} | "\(.modmask),\(.key)@\(.keycode),\(.description),\(.dispatcher),\(.arg)"' | \
        sed -r \
            -e 's/null//' \
            -e 's,uwsm app -- ,,' \
            -e 's/@0//' \
            -e 's/,@/,code:/' \
            -e 's/^0,/,/' \
            -e 's/^1,/SHIFT,/' \
            -e 's/^4,/CTRL,/' \
            -e 's/^5,/SHIFT CTRL,/' \
            -e 's/^8,/ALT,/' \
            -e 's/^9,/SHIFT ALT,/' \
            -e 's/^12,/CTRL ALT,/' \
            -e 's/^13,/SHIFT CTRL ALT,/' \
            -e 's/^64,/SUPER,/' \
            -e 's/^65,/SUPER SHIFT,/' \
            -e 's/^68,/SUPER CTRL,/' \
            -e 's/^69,/SUPER SHIFT CTRL,/' \
            -e 's/^72,/SUPER ALT,/' \
            -e 's/^73,/SUPER SHIFT ALT,/' \
            -e 's/^76,/SUPER CTRL ALT,/' \
            -e 's/^77,/SUPER SHIFT CTRL ALT,/'
    }

    # Parse and format keybindings
    #
    # `awk` does the heavy lifting:
    # - Set the field separator to a comma ','.
    # - Joins the key combination (e.g., "SUPER + Q").
    # - Joins the command that the key executes.
    # - Prints the action as a tab-separated sort key, then the aligned line.
    parse_bindings() {
      awk -F, '
    {
        # Combine the modifier and key (first two fields)
        key_combo = $1 " + " $2;

        # Clean up: strip leading "+" if present, trim spaces
        gsub(/^[ \t]*\+?[ \t]*/, "", key_combo);
        gsub(/[ \t]+$/, "", key_combo);

        # Use description, if set
        action = $3;

        if (action == "") {
            # Reconstruct the command from the remaining fields
            for (i = 4; i <= NF; i++) {
                action = action $i (i < NF ? "," : "");
            }

            # Clean up trailing commas, remove leading "exec, ", and trim
            sub(/,$/, "", action);
            gsub(/(^|,)[[:space:]]*exec[[:space:]]*,?/, "", action);
            gsub(/^[ \t]+|[ \t]+$/, "", action);
            gsub(/[ \t]+/, " ", key_combo);  # Collapse multiple spaces to one

            # Escape XML entities
            gsub(/&/, "\\&amp;", action);
            gsub(/</, "\\&lt;", action);
            gsub(/>/, "\\&gt;", action);
            gsub(/"/, "\\&quot;", action);
            gsub(/'"'"'/, "\\&apos;", action);
        }

        if (action != "") {
            printf "%s\t%-35s → %s\n", action, key_combo, action;
        }
    }'
    }

    # Static tmux bindings from modules/terminals/tmux (not visible to hyprctl).
    # Format: keys :: action
    tmux_bindings() {
      awk -F' :: ' '{ printf "%s\t%-35s → %s\n", "tmux: " $2, $1, "tmux: " $2 }' <<'EOF'
  Ctrl+A, | :: Split pane vertically
  Ctrl+A, \ :: Split pane horizontally
  Ctrl+A, Down :: Split within column, down
  Ctrl+A, Right :: Split within column, right
  Ctrl+A, Shift+Left :: Swap column left (repeatable)
  Ctrl+A, Shift+Right :: Swap column right (repeatable)
  Ctrl+A, { :: Swap pane with previous
  Ctrl+A, } :: Swap pane with next
  Ctrl+A, Ctrl+O :: Rotate panes in window
  Ctrl+A, ! :: Break pane into its own window
  Ctrl+A, Ctrl+S :: Session picker (sesh)
  Ctrl+A, Ctrl+R :: Reload tmux config
  Ctrl+A, Ctrl+A :: Send literal prefix
  Ctrl+A, Tab :: Extrakto popup
  Ctrl+A, S :: Resurrect save
  Ctrl+A, R :: Resurrect restore
  Ctrl+A, F :: tmux-fzf menu
  Ctrl+Shift+Enter :: New column right of this pane
  Ctrl+Shift+L :: Next layout
  Ctrl+Shift+M :: Toggle pane zoom
  Ctrl+Shift+T :: New window (current directory)
  Ctrl+Shift+[ :: Previous window
  Ctrl+Shift+] :: Next window
  Ctrl+Shift+Alt+[ :: Move window left
  Ctrl+Shift+Alt+] :: Move window right
  Ctrl+Shift+Left/Right/Up/Down :: Focus pane in direction (zoomed)
  Alt+1 .. Alt+9 :: Focus pane by index; active pane goes to last pane
  Ctrl+T :: Workmux dashboard popup
  Ctrl+E :: Workmux sidebar toggle
  Alt+J / Alt+K :: Workmux sidebar next / previous agent
  Shift+Enter :: Send Shift+Enter to application
  Double-click :: Select word and copy
  Triple-click :: Select line and copy
  Drag :: Select and copy
  Copy mode, v :: Begin selection
  Copy mode, Ctrl+V :: Toggle rectangle selection
  Copy mode, y :: Copy selection
  EOF
    }

    { dynamic_bindings | sort -u | parse_bindings; tmux_bindings; } | \
      sort -f -t $'\t' -k1,1 | \
      cut -f2- | \
      ${pkgs.rofi}/bin/rofi -dmenu -theme xl -theme-str 'listview { lines: 16; }' -p 'Keybindings'
''
