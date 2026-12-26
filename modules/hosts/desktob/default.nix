{ inputs, config, ... }:
let
  inherit (config.aspects) nixos;
in
{
  flake.modules.nixos.desktob =
    {
      pkgs,
      lib,
      config,
      ...
    }:
    with lib;
    let
      inherit (config.sops) secrets;
      wgIp = "10.64.1.6";
    in
    {
      antob = {
        systemd-networking = {
          hostName = "desktob";
          # Derived from `head -c 8 /etc/machine-id`
          hostId = "672fb36e";
          enableWoL = true;
        };

        alacritty.fontSize = 14;

        hyprland.lockEnabled = false;

        kitty.fontSize = 14;

        rescue = {
          resticEnvFile = secrets.restic_env_file.path;
        };

        clipperd = {
          bindIp = wgIp;
        };

        voxtype = {
          package = pkgs.voxtype-vulkan;
        };

        llama-cpp = {
          package = inputs.llama-cpp-src.packages.${pkgs.stdenv.hostPlatform.system}.vulkan;
          runAsService = true;
          host = "0.0.0.0";
          openFirewallInterfaces = [ "wg0" ];
          apiKeyFile = secrets.llama_api_key.path;
          hfTokenSecret = "hf_token";
        };

        # Transcribes the ZeroClaw assistant's Telegram voice notes for hyllan.
        whisper-server = {
          # TODO: drop prev once llama-cpp builds with Vulkan without downloading shaderc.
          package = pkgs.prev.whisper-cpp-vulkan;
          host = "0.0.0.0";
          allowedClients.wg0 = [ "10.64.1.2" ];
          language = "sv";
          # KB-Whisper: Whisper large-v3 fine-tuned on Swedish by the National Library of Sweden.
          model = pkgs.fetchurl {
            name = "kb-whisper-large-ggml-model.bin";
            url = "https://huggingface.co/KBLab/kb-whisper-large/resolve/d5d5984b4d8f7c4847a8ea203f1976285fb28300/ggml-model.bin";
            sha256 = "b66f2dda369a88f6c03fe37326d7cc37aa216f6f34e6fc1be686e497ba9c2f39";
          };
        };

        ollama = {
          # TODO: drop prev once ollama-vulkan builds without downloading shaderc.
          package = pkgs.prev.ollama-vulkan;
          host = "0.0.0.0";
          openFirewallInterfaces = [ "wg0" ];
        };

        gaming.display = {
          # Steam launch options: `gamemoderun gamescope --mangoapp -- %command%`
          # Light games add `-w 3440 -h 1440 -F linear`
          width = 2560;
          height = 1080;
          outputWidth = 5120;
          outputHeight = 2160;
          refresh = 165;
          filter = "fsr";
        };

      };

      imports = with nixos; [
        workstation
        gaming
        ddcutil
        solaar
        ollama
        llama-cpp
        whisper-server
        voxtype
        rescue
      ];

      environment.systemPackages = with pkgs; [
        nvtop
        mesa-demos
        rocmPackages.rocminfo
        s-tui
        calibre
        spotify
        inputs.roost.packages.${pkgs.stdenv.hostPlatform.system}.default
      ];

      # Only use 5GHz WiFi. iwd only roams on weak signal, so once it lands on
      # 2.4GHz (e.g. after resume or a router reboot) it never moves back to 5GHz.
      # Keeping off 2.4GHz also leaves that band to the Bolt/Bluetooth mouse.
      networking.wireless.iwd.settings.Rank.BandModifier2_4GHz = "0.0";

      # eth0 is only a Wake-on-LAN cable to pidesk and never gets a lease.
      systemd.network.networks."10-lan".linkConfig.RequiredForOnline = mkForce "no";

      # Enable ROCm support in nixpkgs
      nixpkgs.config.rocmSupport = true;

      # Sops secrets
      sops.secrets = {
        wg0_private_key.sopsFile = ./secrets.yaml;
        llama_api_key.sopsFile = ./secrets.yaml;
        hf_token = {
          sopsFile = ./secrets.yaml;
          owner = config.antob.user.name;
        };
        restic_env_file = {
          sopsFile = ../common/secrets.yaml;
        };
      };

      system.stateVersion = "22.11";
    };

  flake.nixosConfigurations.desktob = inputs.nixpkgs.lib.nixosSystem { modules = [ nixos.desktob ]; };
}
