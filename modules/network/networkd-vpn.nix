{
  flake.modules.nixos.networkd-vpn =
    {
      config,
      lib,
      ...
    }:

    with lib;
    let
      cfg = config.antob.networkd-vpn;
      inherit (config.sops) secrets;
    in
    {
      options.antob.networkd-vpn = with types; {

        vpns = mkOption {
          type = listOf (submodule {
            options = {
              interface = mkOption {
                type = str;
                description = ''
                  Network interface the VPN creates. Used to detect whether the
                  VPN is active.
                '';
              };
              type = mkOption {
                type = enum [
                  "systemd"
                  "snx"
                ];
                default = "systemd";
                description = ''
                  How the VPN is controlled. `systemd` starts/stops `unitName`,
                  `snx` connects/disconnects the snx-rs profile `snxProfile`.
                '';
              };
              unitName = mkOption {
                type = nullOr str;
                default = null;
                description = "Systemd unit name (type `systemd`).";
              };
              snxProfile = mkOption {
                type = nullOr str;
                default = null;
                description = "snx-rs profile name or UUID (type `snx`).";
              };
              label = mkOption {
                type = str;
                description = "Display label of the VPN.";
              };
            };
          });
          default = [ ];
          example = literalExpression ''
            [
              {
                interface = "mullvad0";
                unitName = "wg-quick-mullvad0";
                label = "Mullvad";
              }
              {
                interface = "snx-work";
                type = "snx";
                snxProfile = "Work";
                label = "Work";
              }
            ]
          '';
          description = ''
            Declarative specification of vpn interfaces, listed in menus in
            this order.
          '';
        };
      };

      config = {
        assertions = map (vpn: {
          assertion = if vpn.type == "systemd" then vpn.unitName != null else vpn.snxProfile != null;
          message = "antob.networkd-vpn.vpns: ${vpn.interface}: type `${vpn.type}` requires `${
            if vpn.type == "systemd" then "unitName" else "snxProfile"
          }` to be set.";
        }) cfg.vpns;

        antob.networkd-vpn.vpns = [
          {
            interface = "protonvpn0";
            label = "Proton VPN (Sweden)";
            unitName = "wg-quick-protonvpn0";
          }
          {
            interface = "protonvpn1";
            label = "Proton VPN (US/New York)";
            unitName = "wg-quick-protonvpn1";
          }
          {
            interface = "peppevpn";
            label = "Peppe VPN";
            unitName = "wg-quick-peppevpn";
          }
          {
            interface = "jonasvpn";
            label = "Jonas VPN";
            unitName = "wg-quick-jonasvpn";
          }
        ];

        networking.wg-quick.interfaces = {
          protonvpn0 = {
            autostart = false;
            mtu = 1380;
            address = [ "10.2.0.2/32" ];
            dns = [ "10.2.0.1" ];
            privateKeyFile = secrets.protonvpn0_private_key.path;

            peers = [
              {
                publicKey = "IjsYenMdJFqbaNdVDx9t9NROTkA4EHBpXVejC36E1Wk=";
                allowedIPs = [
                  "0.0.0.0/0"
                  "::/0"
                ];
                endpoint = "62.93.166.122:51820";
                persistentKeepalive = 25;
              }
            ];
          };
          protonvpn1 = {
            autostart = false;
            mtu = 1380;
            address = [ "10.2.0.2/32" ];
            dns = [ "10.2.0.1" ];
            privateKeyFile = secrets.protonvpn1_private_key.path;

            peers = [
              {
                publicKey = "XsJ968M1eNOuehhnuFTAtlTpzQfyFLpYTzo3L6Xe8EA=";
                allowedIPs = [
                  "0.0.0.0/0"
                  "::/0"
                ];
                endpoint = "89.187.179.55:51820";
                persistentKeepalive = 25;
              }
            ];
          };
          peppevpn = {
            autostart = false;
            address = [ "10.77.0.3/32" ];
            privateKeyFile = secrets.peppevpn_private_key.path;

            peers = [
              {
                publicKey = "KVwrx2YsBSIJ6sjQ3j63ry6Xmc7S9EBKJga8U12CEic=";
                allowedIPs = [ "10.77.0.1/32" ];
                endpoint = "213.238.195.248:51820";
                persistentKeepalive = 25;
              }
            ];
          };
          jonasvpn = {
            autostart = false;
            address = [ "10.78.0.2/32" ];
            privateKeyFile = secrets.jonasvpn_private_key.path;

            peers = [
              {
                publicKey = "8y2HvW876ffHJcsL1+0Npq7wRlTmZzu23YVBn5kQcHo=";
                allowedIPs = [ "192.168.5.0/24" ];
                endpoint = "37.123.189.53:51820";
                persistentKeepalive = 25;
              }
            ];
          };
        };

        sops.secrets = {
          jonasvpn_private_key = { };
          peppevpn_private_key = { };
          protonvpn0_private_key = { };
          protonvpn1_private_key = { };
        };
      };
    };

}
