{
  flake.modules.homeManager.umbriel =
    let
      floating = width: height: {
        default_floating = true;
        default_floating_size_px = { inherit width height; };
        default_position = {
          x = 0;
          y = 0;
          anchor = "center";
        };
      };
    in
    {
      # Ported from hyprland/rules.nix. Rules combine in order, later values win.
      programs.umbriel.settings = {
        window_rule = [
          # Just a dash of opacity by default
          {
            opacity = 0.95;
            blur = true;
          }
          {
            match.app_id = [
              "^(zoom|vlc|mpv|com.github.PintaProject.Pinta|imv|org.gnome.NautilusPreviewer|X64)$"
              "^(firefox|Alacritty|org.gnome.Nautilus|dev.noctalia.luciole)$"
              "^(gamescope|steam_app_.*)$"
            ];
            opacity = 1.0;
          }

          # Scroll faster in the terminal
          {
            match.app_id = "^(Alacritty|kitty)$";
            touchpad_scroll_factor = 1.5;
          }

          # Floating windows: 800x600, lg 1100x700, xl 1600x950
          (
            {
              match.app_id = "(Wiremix|org.gnome.NautilusPreviewer|com.gabm.satty|About|TUI.float)";
            }
            // floating 800 600
          )
          (
            {
              match.app_id = "(xdg-desktop-portal-gtk|DesktopEditors|org.gnome.Nautilus)";
              match.title = "^(Open.*Files?|Open Folder|Save.*Files?|Save.*As|Save|All Files)";
            }
            // floating 800 600
          )
          # Steam's main window is titled "Steam"; Properties, Friends, Settings etc. are not
          ({ match.app_id = "^steam$"; } // floating 1100 700)
          {
            match.app_id = "^steam$";
            match.title = "^(Steam)?$";
            default_floating = false;
          }
          (
            {
              match.app_id = "^md.obsidian.Obsidian$";
              match.title = "^Settings - .*Obsidian.*$";
            }
            // floating 1100 700
          )
          ({ match.app_id = "(TUI.float.lg|X64|wdisplays)"; } // floating 1100 700)
          ({ match.app_id = "TUI.float.xl"; } // floating 1600 950)

          # Noctalia settings
          ({ match.app_id = "^dev.noctalia.Noctalia$"; } // floating 1080 960)
          # Luciole's file picker for other apps (portal FileChooser)
          ({ match.app_id = "^dev.noctalia.luciole-chooser$"; } // floating 1100 700)
          # Umbriel's own dialogs
          ({ match.app_id = "^dev.noctalia.UmbrielSharePicker$"; } // floating 800 600)
          ({ match.app_id = "^dev.noctalia.UmbrielShortcuts$"; } // floating 940 640)

          # fs-uae
          (
            {
              match.app_id = "fs-uae";
              opacity = 1.0;
            }
            // floating 960 768
          )

          # Picture-in-picture: float, pin and keep in the top-right corner
          {
            match.title = "^(Picture.?in.?[Pp]icture)$";
            default_floating = true;
            default_pinned = true;
            default_maximize = false;
            default_floating_size_px = {
              width = 600;
              height = 338;
            };
            default_position = {
              x = 40;
              y = 40;
              anchor = "top_right";
            };
            border_width = 0;
            opacity = 1.0;
          }

          # Bitwarden browser extension popup. Rules re-apply when Firefox sets the real title.
          (
            {
              match.app_id = "^firefox$";
              match.title = "Extension: \\(Bitwarden Password Manager\\)";
              block_capture = true;
            }
            // floating 500 800
          )

          # Keep password managers out of screen shares
          {
            match.app_id = "^([bB]itwarden)$";
            block_capture = true;
          }

          # Don't let Telegram steal focus on new messages
          {
            match.app_id = "^org.telegram.desktop$";
            focus_on_activate = false;
          }

          # Fullscreen screensaver
          {
            match.app_id = "Screensaver";
            default_fullscreen = true;
          }
        ];

        layer_rule = [
          # Noctalia shell surfaces
          {
            match.namespace = "^noctalia-(bar-.+|notification|dock|panel|attached-panel|osd|window-switcher|desktop-widget-.*)$";
            blur = true;
            blur_ignore_alpha = 0.5;
            blur_popups = true;
          }
          # Surfaces that open over windows blur the live content behind them
          {
            match.namespace = "^noctalia-(notification|dock|panel|attached-panel|osd|window-switcher)$";
            blur_optimized = false;
          }
        ];
      };
    };
}
