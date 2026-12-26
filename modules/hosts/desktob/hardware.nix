{ inputs, ... }:
{
  flake.modules.nixos.desktob =
    {
      lib,
      pkgs,
      modulesPath,
      ...
    }:

    {
      imports = [
        (modulesPath + "/installer/scan/not-detected.nix")
        inputs.nixos-hardware.nixosModules.framework-desktop-amd-ai-max-300-series
      ];

      boot = {
        # TODO: drop once nixpkgs ships xone >= 0.6.1 (0.5.8 does not build on Linux 7.4).
        kernelPackages = pkgs.linuxPackages_latest.extend (
          final: prev: {
            xone = prev.xone.overrideAttrs (old: {
              version = "0.6.1";
              src = pkgs.fetchFromGitHub {
                owner = "dlundqvist";
                repo = "xone";
                tag = "v0.6.1";
                hash = "sha256-fSxR+lW9yH1CElmBn95wKSxJcXIxQgpsTzxrglc09rU=";
              };
            });
          }
        );

        supportedFilesystems = [
          "nfs"
          "nfs4"
        ];

        initrd = {
          availableKernelModules = [
            "nvme"
            "xhci_pci"
            "thunderbolt"
            "usbhid"
            "usb_storage"
            "sd_mod"
          ];
          kernelModules = [ ];
        };

        extraModulePackages = [ ];
        kernelParams = [
          "nohibernate"
          # Increasing the VRAM allocation on AMD AI APUs
          # Calculation: `([size in GB] * 1024 * 1024 * 1024) / 4.096`
          "ttm.pages_limit=27648000" # 108 GB
          "ttm.page_pool_size=27648000" # 108 GB
          "btusb.enable_autosuspend=0" # Prevent BT mouse sleep
        ];

        # Enable emulated systems for cross-compilation
        binfmt.emulatedSystems = [ "aarch64-linux" ];
      };

      # Wake from suspend by the Bluetooth keyboard only, not the mouse on the Logitech Bolt receiver.
      services.udev.extraRules = ''
        ACTION=="add", SUBSYSTEM=="usb", ATTR{idVendor}=="0e8d", ATTR{idProduct}=="0717", ATTR{power/wakeup}="enabled"
        ACTION=="add", SUBSYSTEM=="usb", ATTR{idVendor}=="046d", ATTR{idProduct}=="c548", ATTR{power/wakeup}="disabled"
      '';

      # Mount data disk
      fileSystems."/mnt/data" = {
        device = "/dev/disk/by-label/data";
        fsType = "ext4";
        options = [
          "noatime"
          "nofail"
          "x-gvfs-show"
        ];
      };

      nixpkgs.hostPlatform = lib.mkDefault "x86_64-linux";
      hardware.enableRedistributableFirmware = true;
    };
}
