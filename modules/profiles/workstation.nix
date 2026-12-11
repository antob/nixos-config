{ inputs, config, ... }:
let
  inherit (config.aspects) nixos;
in
{
  # Shared by the personal machines (desktob, laptob).
  flake.modules.nixos.workstation =
    { config, ... }:
    let
      inherit (config.sops) secrets;
    in
    {
      imports = with nixos; [
        inputs.nur.modules.nixos.default
        common
        desktop
        persistence
        atuin
        checkpoint-vpn
        lumen
        clipperd
        restic-backup
        wireguard
        podman
        llm-agents
        networkd-vpn
        systemd-networking
        hyprland
        keyring
        tailscale
        neovim
      ];

      antob = {
        git.dirEmails = {
          "~/Projects/obit/" = "tobias.lindholm@oborgen.se";
          "~/Projects/puzzel/" = "tobias.lindholm@puzzel.com";
        };

        llm-agents.claudeDesktopProfiles = [
          "puzzel"
          "obit"
        ];

        podman = {
          storageDriver = "btrfs";
        };

        restic-backup = {
          paths = [
            "${config.antob.persistence.path}/safe"
          ];
          passwordFile = secrets.restic_client_backup_password.path;
        };

        persistence = {
          home.directories = [
            ".config/vice"
            ".RetroDebugger"
            ".C64Debugger"
            # ".nuget"
            # ".microsoft"
            # ".dotnet"
          ];
          safe.home.directories = [
            ".aws"
          ];
        };
      };

      # Run generic Linux binaries.
      programs.nix-ld.enable = true;

      # Sops secrets; each host adds its own wg0_private_key sopsFile
      sops = {
        defaultSopsFile = ../hosts/common/workstation-secrets.yaml;
        secrets = {
          wg0_private_key = {
            owner = "systemd-network";
          };
          restic_client_backup_password.sopsFile = ../hosts/common/secrets.yaml;
          github_copilot_token = {
            owner = config.antob.user.name;
          };
          openrouter_api_key = {
            owner = config.antob.user.name;
          };
        };
      };
    };
}
