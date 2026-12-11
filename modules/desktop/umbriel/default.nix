{ inputs, config, ... }:
let
  inherit (config.aspects) homeManager nixos;
  inherit (config.flake.lib) mkOpt;
in
{
  flake.modules.nixos.umbriel =
    {
      config,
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
            "Per-output Umbriel settings, written to [output.<name>] in config.toml (connector or monitor identity). Listed outputs hold global numbered workspaces. Set mode, position and scale in displayProfiles instead.";
        lockEnabled =
          mkOpt bool true
            "Whether Mod + L locks the session. When false it turns the screen off instead.";
        lidOutput =
          mkOpt (nullOr str) null
            "Built-in panel (connector name) removed from the desktop while the laptop lid is closed.";
      };

      config = {
        programs.umbriel.enable = true;

        home-manager.sharedModules = [ homeManager.umbriel ];

        antob.system.env = {
          # Hint electron apps to use wayland
          NIXOS_OZONE_WL = "1";
          QT_QPA_PLATFORMTHEME = "gtk3";
        };

        environment.systemPackages = with pkgs; [
          sushi
          jq
          impala
          bluetui
          wiremix
          pamixer
          wl-clipboard
          libqalculate
          libnotify
        ];

        systemd.services."getty@tty1" = mkIf config.antob.user.autoLogin {
          overrideStrategy = "asDropin";
          serviceConfig.ExecStart = [
            ""
            "@${pkgs.util-linux}/sbin/agetty agetty --login-program ${config.services.getty.loginProgram} --autologin ${config.antob.user.name} --noclear --keep-baud %I 115200,38400,9600 $TERM"
          ];
        };

        # start-umbriel re-enters a login shell once to pick up the profile environment;
        # UMBRIEL_LOGIN_REENTRY marks that shell, so it does not start Umbriel again.
        environment.loginShellInit = ''
          if [ -z "''${UMBRIEL_LOGIN_REENTRY:-}" ] && [ -z "''${WAYLAND_DISPLAY:-}" ] && [ "$(tty)" = /dev/tty1 ]; then
            exec start-umbriel
          fi
        '';
      };
    };

  flake.modules.homeManager.umbriel =
    {
      config,
      osConfig,
      lib,
      ...
    }:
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

      # Theme for hyprtoolkit apps, e.g. the hyprpolkitagent dialog.
      home.file.".config/hypr/hyprtoolkit.conf".text = ''
        background = rgba(${colors.base00}ff)
        base = rgba(${colors.base01}ff)
        alternate_base = rgba(${colors.base02}ff)
        text = rgba(${colors.base05}ff)
        bright_text = rgba(${colors.base00}ff)
        accent = rgba(${colors.base0D}ff)
        accent_secondary = rgba(${colors.base0C}ff)
      '';

      dconf.settings."org/gnome/desktop/interface" = {
        color-scheme = "prefer-dark";
        accent-color = "teal";
        gtk-theme = config.gtk.theme.name;
        cursor-theme = cursor.name;
        cursor-size = cursor.size;
      };

      programs.umbriel = {
        enable = true;
        settings = {
          # Docked, logind ignores the lid, so the panel leaves the desktop and its windows
          # move to the external monitor. Undocked, the system suspends anyway.
          events = lib.mkIf (osConfig.antob.umbriel.lidOutput != null) (
            let
              umbriel = "${osConfig.programs.umbriel.package}/bin/umbriel";
              output = osConfig.antob.umbriel.lidOutput;
            in
            {
              lid_close = "${umbriel} msg output-disable ${output}";
              lid_open = "${umbriel} msg output-enable ${output}";
            }
          );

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
