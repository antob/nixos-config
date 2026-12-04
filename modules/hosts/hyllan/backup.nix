{ config, ... }:
let
  inherit (config.flake.lib) hyllanBackupsBaseRepo;
in
{
  flake.modules.nixos.hyllan =
    {
      config,
      pkgs,
      lib,
      ...
    }:

    let
      inherit (config.sops) secrets;
      baseMountPoint = "/mnt/restic-snapshot";
      baseRepo = hyllanBackupsBaseRepo;

      mkResticBackups =
        backups:
        builtins.listToAttrs (
          map (
            {
              name,
              dataset ? name,
              paths ? [ "" ],
              excludes ? [ ],
            }:
            {
              inherit name;
              value = {
                initialize = true;
                environmentFile = secrets.restic_env_file.path;
                repository = "${baseRepo}/${dataset}";

                paths = map (path: "${baseMountPoint}/${dataset}${path}") paths;
                exclude = map (exclude: "${baseMountPoint}/${dataset}${exclude}") excludes;

                backupPrepareCommand = ''
                  # Clear leftovers from an interrupted run
                  ${pkgs.util-linux}/bin/umount ${baseMountPoint}/${dataset} 2>/dev/null || true
                  ${pkgs.zfs}/bin/zfs destroy zpool/${dataset}@restic-backup 2>/dev/null || true

                  ${pkgs.zfs}/bin/zfs snapshot zpool/${dataset}@restic-backup
                  mkdir -p ${baseMountPoint}/${dataset}
                  ${pkgs.util-linux}/bin/mount -t zfs zpool/${dataset}@restic-backup ${baseMountPoint}/${dataset}
                '';

                backupCleanupCommand = ''
                  ${pkgs.util-linux}/bin/umount ${baseMountPoint}/${dataset}
                  ${pkgs.zfs}/bin/zfs destroy zpool/${dataset}@restic-backup
                  rmdir ${baseMountPoint}/${dataset}
                '';

                timerConfig = {
                  OnCalendar = "01:05";
                  Persistent = true;
                  RandomizedDelaySec = "30m";
                };

                pruneOpts = [
                  "--keep-daily 7"
                  "--keep-weekly 4"
                  "--keep-monthly 12"
                ];
              };
            }
          ) backups
        );
    in
    {
      antob.agent-access.logUnits = map (name: "restic-backups-${name}") (
        lib.attrNames config.services.restic.backups
      );

      services.restic.backups = mkResticBackups [
        {
          name = "hass";
        }
        {
          name = "photoprism";
        }
        {
          name = "mysql";
        }
        {
          name = "postgresql";
        }
        {
          name = "public_share";
        }
        {
          name = "private_share";
        }
        {
          name = "restic-server";
        }
        {
          name = "syncthing";
          excludes = [
            "/services/syncthing/Projects"
          ];
        }
        {
          name = "tank";
          paths = [
            "/services/vaultwarden"
            "/services/mass"
            "/services/caddy"
            "/services/esphome"
            "/services/forgejo"
            "/services/freshrss"
            "/services/zeroclaw"
            "/services/roost"
          ];
        }
      ];

      # The restic module hardcodes PrivateTmp=true, which hides the ZFS mount
      # from ExecStart. Disable it so the snapshot mount survives into the backup.
      systemd.services =
        lib.genAttrs (map (name: "restic-backups-${name}") (lib.attrNames config.services.restic.backups))
          (name: {
            serviceConfig.PrivateTmp = lib.mkForce false;
          });

      sops.secrets.restic_env_file = {
        sopsFile = ../common/secrets.yaml;
      };
    };
}
