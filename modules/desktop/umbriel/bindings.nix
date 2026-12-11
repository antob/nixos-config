{
  flake.modules.homeManager.umbriel =
    {
      osConfig,
      lib,
      pkgs,
      ...
    }:
    let
      inherit (lib) getExe optionalAttrs;
      umbriel = osConfig.programs.umbriel.package;
      script = file: args: getExe (pkgs.callPackage file ({ inherit umbriel; } // args));

      ipc = "spawn noctalia msg";
      kitty = "${pkgs.kitty}/bin/kitty";
      tuiTerminal = "${pkgs.alacritty}/bin/alacritty";

      cmd-launch-webapp = getExe (
        pkgs.callPackage ../_scripts/cmd-launch-webapp.nix { inherit (osConfig.antob.rofi) launchPrefix; }
      );
      cmd-peek-bar = getExe (pkgs.callPackage ../_scripts/cmd-peek-bar.nix { });
      dm-firefox-profile = getExe (
        pkgs.callPackage ../_scripts/dm-firefox-profile.nix { config = osConfig; }
      );
      dm-herdr-session = getExe (
        pkgs.callPackage ../_scripts/dm-herdr-session.nix { config = osConfig; }
      );
      dm-vpn =
        if osConfig.antob ? networkd-vpn then
          getExe (pkgs.callPackage ../_scripts/dm-networkd-vpn.nix { config = osConfig; })
        else
          getExe (pkgs.callPackage ../_scripts/dm-nm-vpn.nix { });
      # Scratchpad apps, all in one pad. The first is shown when none was used yet.
      pad = "scratch";
      scratchpadApps = [
        {
          appId = "chrome-music.antob.net__-Default";
          cmd = "${cmd-launch-webapp} https://music.antob.net";
        }
        {
          appId = "scratchpad";
          cmd = "${kitty} --class scratchpad";
        }
      ];
      cmd-scratchpad = script ./_files/scripts/cmd-umbriel-scratchpad.nix {
        inherit pad;
        members = scratchpadApps;
      };
      cmd-swap-workspace = script ./_files/scripts/cmd-umbriel-swap-workspace.nix { };

      once = action: {
        inherit action;
        repeat = false;
      };
      locked = action: {
        inherit action;
        allow_when_locked = true;
      };
      wheel = action: {
        inherit action;
        cooldown_ms = 150;
      };

      workspaceBinds = lib.listToAttrs (
        lib.concatMap (
          i:
          let
            n = toString i;
          in
          [
            (lib.nameValuePair "Mod+${n}" "workspace-switch ${n} --create")
            (lib.nameValuePair "Mod+Shift+${n}" "window-move-to-workspace ${n} --create")
          ]
        ) (lib.range 1 9)
      );

      # Same pattern as windows: Mod+Alt focuses, +Shift moves the window, +Ctrl the workspace
      monitorBinds = lib.concatMapAttrs (key: dir: {
        "Mod+Alt+${key}" = "output-focus-${dir}";
        "Mod+Alt+Shift+${key}" = "window-move-to-output-${dir}";
        "Mod+Alt+Ctrl+${key}" = "workspace-move-to-output-${dir}";
      }) (lib.genAttrs [ "Left" "Right" "Up" "Down" ] lib.toLower);
    in
    {
      # Ported from hyprland/bindings.nix and bindings-layout.nix. Not ported:
      # Mod+Alt+O (monocle), Mod+BackSpace (swap with master), Ctrl+grave (scratchpad
      # overview), Mod+O pop-out (Mod+V floats; Mod+O opens the workspace overview
      # instead). Mod+Shift+P opens wdisplays instead of nwg-displays. Mod+drag and
      # Mod+right-drag are built in.
      programs.umbriel.settings = {
        scratchpad = [
          {
            name = pad;
            hide_when_empty = true;
            proportional_size = true;
          }
          # Never shown: holds the browsers' "sharing your screen" indicator windows
          {
            name = "hidden";
            capture_launches = false;
          }
        ];

        window_rule = [
          # Scratchpad apps always open in the pad and show it, also when started
          # from a launcher
          {
            match.app_id = map (app: "^${lib.escapeRegex app.appId}$") scratchpadApps;
            default_scratchpad = pad;
            default_focused = true;
            default_floating_size = {
              width = 0.7;
              height = 0.7;
            };
            default_position = {
              x = 0;
              y = 0;
              anchor = "center";
            };
          }
          {
            match.title = "(.*is sharing.*|.*Sharing Indicator)";
            default_scratchpad = "hidden";
            default_focused = false;
          }
        ];

        keybinds =
          workspaceBinds
          // monitorBinds
          // {
            # Noctalia ------------------------------------------------------------
            "Mod+Space" = once "${ipc} panel-toggle launcher";
            "Mod+S" = once "${ipc} panel-toggle control-center";
            "Mod+Comma" = once "${ipc} settings-toggle";
            "Mod+X" = once "${ipc} panel-open session";
            "Mod+L" = once (
              if osConfig.antob.umbriel.lockEnabled then
                "${ipc} session lock"
              else
                # Delayed so the release of the keys themselves does not wake the screen again
                "spawn sleep 0.3; noctalia msg dpms-off"
            );
            "Mod+U" = once "${ipc} caffeine-toggle";
            "Alt+Tab" = once "${ipc} window-switcher hold";
            "Alt+Shift+Tab" = once "${ipc} window-switcher hold reverse";
            # Modifier-only binds fire on release, only when Mod was not part of a combo
            "Mod" = "spawn ${cmd-peek-bar}";

            # Media keys ----------------------------------------------------------
            "XF86AudioRaiseVolume" = locked "${ipc} volume-up";
            "XF86AudioLowerVolume" = locked "${ipc} volume-down";
            "XF86AudioMute" = locked "${ipc} volume-mute" // {
              repeat = false;
            };
            "XF86AudioMicMute" = locked "${ipc} mic-mute" // {
              repeat = false;
            };
            "XF86MonBrightnessUp" = locked "${ipc} brightness-up";
            "XF86MonBrightnessDown" = locked "${ipc} brightness-down";

            # Apps ----------------------------------------------------------------
            "Mod+Return" = once "spawn ${kitty} tmux-attach-unused";
            "Mod+Shift+Return" = once "spawn ${kitty}";
            "Mod+Alt+Return" = once "spawn ${dm-herdr-session}";
            "Mod+E" = once "spawn luciole";
            "Mod+W" = once "spawn firefox";
            "Mod+Shift+W" = once "spawn ${dm-firefox-profile}";
            "Mod+N" = once "spawn ${tuiTerminal} --class=TUI.float.lg -e ${pkgs.impala}/bin/impala";
            "Mod+B" = once "spawn ${tuiTerminal} --class=TUI.float.lg -e ${getExe pkgs.bluetui}";
            "Mod+T" = once "spawn ${tuiTerminal} --class=TUI.float.xl -e ${getExe pkgs.bottom}";
            # Apply also saves the layout as a kanshi profile (see displays.nix)
            "Mod+Shift+P" = once "spawn ${getExe pkgs.wdisplays}";

            # Scratchpads: Mod+grave toggles the last used one, Mod+Left/Right
            # step between them while one is open
            "Mod+Grave" = once "spawn ${cmd-scratchpad} toggle";
            "Mod+Escape" = once "spawn ${cmd-scratchpad} hide";

            # Menus ---------------------------------------------------------------
            "Mod+D" = once "spawn ${pkgs.rofi}/bin/rofi -show drun -show-icons";
            "Mod+Ctrl+E" = once "spawn rofimoji --prompt Emojis --action copy";
            "Mod+P" = once "spawn ${dm-vpn}";
            "Mod+K" = once "cheatsheet-toggle";

            # Utilities -----------------------------------------------------------
            "Print" = once "${ipc} screenshot-region";
            # The MX Mechanical Mini screenshot key sends Super+Shift+S in Windows mode.
            "Mod+Shift+S" = once "${ipc} screenshot-region";
            "Mod+Print" = once "${ipc} color-pick";

            # Layouts -------------------------------------------------------------
            "Mod+Alt+M" = once "workspace-set-layout master";
            "Mod+Alt+S" = once "workspace-set-layout scrolling";

            # Windows -------------------------------------------------------------
            "Mod+Q" = once "window-close";
            "Mod+V" = once "window-toggle-floating";
            "Mod+F" = once "window-toggle-fullscreen";
            "Mod+M" = once "window-toggle-maximize";
            "Mod+O" = once "overview-toggle";
            "Mod+Shift+V" = once "window-focus-switch-floating";

            # Focus ---------------------------------------------------------------
            "Mod+Up" = "window-focus-or-workspace-up";
            "Mod+Down" = "window-focus-or-workspace-down";
            "Mod+Left" = "spawn ${cmd-scratchpad} prev";
            "Mod+Right" = "spawn ${cmd-scratchpad} next";
            "Mod+Tab" = "window-focus-next";
            "Mod+Shift+Tab" = "window-focus-previous";

            # Move windows and columns --------------------------------------------
            "Mod+Shift+Left" = "column-move-left";
            "Mod+Shift+Right" = "column-move-right";
            "Mod+Shift+Up" = "window-move-or-workspace-up";
            "Mod+Shift+Down" = "window-move-or-workspace-down";
            "Mod+BracketLeft" = "window-consume-or-expel-left";
            "Mod+BracketRight" = "window-consume-or-expel-right";
            "Mod+Period" = "window-consume-or-expel-right";

            # Resize --------------------------------------------------------------
            "Mod+Minus" = "window-modify-primary-extent -0.1";
            "Mod+Equal" = "window-modify-primary-extent +0.1";
            "Mod+Shift+Minus" = "window-modify-secondary-extent -0.1";
            "Mod+Shift+Equal" = "window-modify-secondary-extent +0.1";
            "Mod+R" = "window-cycle-primary-extent";

            # Workspaces ----------------------------------------------------------
            "Mod+Page_Down" = "workspace-next";
            "Mod+Page_Up" = "workspace-previous";
            "Mod+WheelDown" = wheel "workspace-next";
            "Mod+WheelUp" = wheel "workspace-previous";
            "Mod+Ctrl+Page_Down" = "window-move-to-workspace-next";
            "Mod+Ctrl+Page_Up" = "window-move-to-workspace-previous";
            "Mod+Ctrl+WheelDown" = wheel "window-move-to-workspace-next";
            "Mod+Ctrl+WheelUp" = wheel "window-move-to-workspace-previous";
            "Mod+Alt+Page_Down" = once "spawn ${cmd-swap-workspace} 1";
            "Mod+Alt+Page_Up" = once "spawn ${cmd-swap-workspace} -1";
            "Alt+Grave" = "workspace-focus-last";

            # Monitors ------------------------------------------------------------
            "Mod+Backslash" = "output-focus-next";

            # Tab groups (Hyprland groups) ----------------------------------------
            "Mod+G" = once "column-toggle-tabbed";
            "Mod+Ctrl+Right" = "column-focus-tab-next";
            "Mod+Ctrl+Left" = "column-focus-tab-previous";
            "Mod+Ctrl+Shift+Right" = "window-consume-right";
            "Mod+Ctrl+Shift+Left" = "window-consume-left";

            # Session -------------------------------------------------------------
            "Mod+Shift+Q" = once "session-quit";
          }
          // optionalAttrs (osConfig.antob ? voxtype) {
            # The MX Mechanical Mini dictation key sends Super+H in Windows mode.
            "Mod+H" = {
              action = "spawn voxtype record start";
              release = "spawn voxtype record stop";
              repeat = false;
            };
          };
      };
    };
}
