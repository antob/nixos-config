{ inputs, config, ... }:
let
  inherit (config.aspects) homeManager nixos;
  inherit (config.flake.lib) mkOpt;
in
{
  flake.modules.nixos.umbriel =
    {
      lib,
      pkgs,
      ...
    }:
    with lib;
    {
      imports = [
        inputs.umbriel.nixosModules.default
      ]
      ++ (with nixos; [
        gtk
        luciole
        nautilus
        noctalia
        rofi
      ]);

      options.antob.umbriel = with types; {
        outputs =
          mkOpt (attrsOf (attrsOf anything)) { }
            "Per-output settings, written to [output.<name>] in config.toml. Listed outputs hold global numbered workspaces.";
      };

      config = {
        # Session is started from a TTY other than tty1 with `start-umbriel`.
        programs.umbriel.enable = true;

        home-manager.sharedModules = [ homeManager.umbriel ];

        environment.systemPackages = with pkgs; [
          jq
          libnotify
          wl-clipboard
        ];
      };
    };

  flake.modules.homeManager.umbriel =
    { osConfig, lib, ... }:
    let
      inherit (osConfig.stylix) cursor;
      inherit (osConfig.lib.stylix) colors;
      color = name: "#${colors.${name}}ff";
    in
    {
      imports = [ inputs.umbriel.homeModules.default ];

      # Starts on graphical-session.target, which umbriel.service binds to. See the
      # Hyprland aspect for why this and not Noctalia's agent.
      services.hyprpolkitagent.enable = true;

      programs.umbriel = {
        enable = true;
        settings = {
          general = {
            autostart = [ "noctalia" ];
            show_cheatsheet = false;
            focus_on_activate = true;
          };

          environment = {
            GDK_BACKEND = "wayland,x11,*";
            QT_QPA_PLATFORM = "wayland;xcb";
            QT_QPA_PLATFORMTHEME = "gtk3";
            SDL_VIDEODRIVER = "wayland";
            MOZ_ENABLE_WAYLAND = "1";
            ELECTRON_OZONE_PLATFORM_HINT = "wayland";
            OZONE_PLATFORM = "wayland";
          };

          input = {
            keyboard = {
              layout = "se";
              variant = "us";
              options = "caps:ctrl_modifier";
              repeat_rate = 40;
              repeat_delay = 200;
            };
            touchpad = {
              natural_scroll = true;
              scroll_factor = 0.4;
              click_method = "clickfinger";
            };
            focus = {
              follows_mouse = "sloppy";
              # Only focus fully visible windows, do not scroll the strip on hover
              follows_mouse_max_scroll = 0.0;
            };
            cursor = {
              theme = cursor.name;
              inherit (cursor) size;
              hide_when_typing = true;
              hide_timeout_ms = 10000;
              # Warp to the window focused from the keyboard, as Hyprland does. Noctalia's
              # window switcher relies on this since 5.7.
              follows_focus = true;
            };
          };

          # Global numbered workspaces on every configured output, like Hyprland
          output = lib.mapAttrs (
            _: settings: { workspaces = "global"; } // settings
          ) osConfig.antob.umbriel.outputs;

          workspaces.back_and_forth = true;

          layout = {
            mode = "scrolling";
            gap = 10;
            extent_presets = [
              0.333
              0.5
              0.667
              1.0
            ];
            scrolling = {
              default_extent_fraction = 1.0;
              center_focused = "on_overflow";
            };
          };

          appearance = {
            border_width = 3;
            corner_radius = 4;
            blur = {
              radius = 3;
              passes = 2;
            };
          };

          colors = {
            background = color "base00";
            text_primary = color "base05";
            text_muted = color "base04";
            accent_primary = color "base0D";
            accent_secondary = color "base0C";
            warning = color "base0A";
            error = color "base08";
            insert_hint = "#${colors.base02}88";
            shadow = "#${colors.base00}ee";
            border = {
              focused = color "base0C";
              unfocused = color "base03";
            };
          };
        };
      };
    };
}
