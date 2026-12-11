{ config, ... }:
let
  inherit (config.flake.lib) mkOpt;
in
{
  flake.modules.nixos.umbriel =
    { lib, ... }:
    {
      options.antob.umbriel.displayProfiles =
        with lib.types;
        mkOpt (attrsOf (listOf (attrsOf anything))) { }
          "kanshi profiles: name to the list of outputs (Home Manager services.kanshi output settings). Mode, position and scale of every output live here, not in antob.umbriel.outputs.";

      config.antob.persistence.home.directories = [
        ".local/state/kanshi" # profiles saved by wdisplays
      ];
    };

  flake.modules.homeManager.umbriel =
    {
      config,
      osConfig,
      lib,
      pkgs,
      ...
    }:
    let
      inherit (lib) getExe' mapAttrsToList;
      kanshi = config.services.kanshi.package;
      savedDir = "${config.xdg.stateHome}/kanshi";
      savedProfiles = "${savedDir}/profiles";
    in
    {
      services.kanshi = {
        enable = true;
        # Saved profiles first: kanshi applies the first profile that matches
        settings = [
          { include = savedProfiles; }
        ]
        ++ mapAttrsToList (name: outputs: {
          profile = { inherit name outputs; };
        }) osConfig.antob.umbriel.displayProfiles;
      };

      # kanshi refuses to start or reload when an included file is missing
      systemd.user.services.kanshi.Service =
        let
          ensureSaved = pkgs.writeShellScript "kanshi-saved-profiles" ''
            ${pkgs.coreutils}/bin/mkdir -p ${savedDir}
            ${pkgs.coreutils}/bin/touch ${savedProfiles}
          '';
        in
        {
          ExecStartPre = "${ensureSaved}";
          ExecReload = lib.mkForce [
            "${ensureSaved}"
            "${getExe' kanshi "kanshictl"} reload"
          ];
        };

      # wdisplays' Apply saves the layout as a kanshi profile for the connected monitors.
      # Point it at the writable saved file: the main config is a read-only store link.
      dconf.settings."network/cycles/wdisplays".save-kanshi-config = true;
      programs.umbriel.settings.environment.WDISPLAYS_KANSHI_CONFIG = savedProfiles;
    };
}
