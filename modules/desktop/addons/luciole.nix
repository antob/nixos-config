{ inputs, config, ... }:
let
  inherit (config.aspects) homeManager;
in
{
  # Binary cache: noctalia.cachix.org, added by the noctalia aspect.
  flake.modules.nixos.luciole =
    { config, ... }:
    {
      imports = [ inputs.luciole.nixosModules.default ];

      programs.luciole.enable = true;

      # FileChooser backend. Only sessions whose portal config prefers it use it:
      # umbriel-portals.conf does, Hyprland's portals.conf does not.
      xdg.portal.extraPortals = [ config.programs.luciole.package ];

      home-manager.sharedModules = [ homeManager.luciole ];

      antob.persistence.home.directories = [
        ".config/luciole" # settings.toml (GUI overrides), colors.toml (Noctalia template)
        ".local/state/luciole" # sidebar layout, per-folder views
      ];
    };

  flake.modules.homeManager.luciole =
    { osConfig, lib, ... }:
    {
      xdg.mimeApps.defaultApplications."inode/directory" = [ "dev.noctalia.luciole.desktop" ];

      # Noctalia renders its palette to ~/.config/luciole/colors.toml
      xdg.configFile."noctalia/luciole.toml" = lib.mkIf (osConfig.programs.noctalia.enable or false) {
        text = /* toml */ ''
          [theme.templates]
          enable_builtin_templates = true
          builtin_ids = ["luciole"]
        '';
      };
    };
}
