{
  flake.modules.nixos.hyllan =
    {
      config,
      lib,
      pkgs,
      ...
    }:

    let
      subdomain = "git";
      port = 3000;
      cfg = config.services.forgejo;
    in
    {
      services = {
        forgejo = {
          enable = true;
          package = pkgs.forgejo;
          # Runs as `git` so SSH passthrough works on the system sshd (port 22).
          user = "git";
          group = "git";
          stateDir = "/mnt/tank/services/forgejo";
          settings = {
            server = {
              DOMAIN = "${subdomain}.antob.net";
              ROOT_URL = "https://${subdomain}.antob.net/";
              HTTP_ADDR = "127.0.0.1";
              HTTP_PORT = port;
            };
            service.DISABLE_REGISTRATION = true;
            mirror.ENABLED = false;
          };
        };

        # Keys registered in Forgejo get a forced command in ~git/.ssh/authorized_keys.
        openssh.extraConfig = ''
          Match User ${cfg.user}
            PermitTTY no
            AllowTcpForwarding no
            AllowAgentForwarding no
            X11Forwarding no
            PermitTunnel no
            PermitUserRC no
            AuthenticationMethods publickey
          Match All
        '';

        caddy.antobProxies."${subdomain}" = {
          hostName = "127.0.0.1";
          inherit port;
        };
      };

      # `forgejo <args>` runs the CLI as the service user with the service's work dir.
      environment.systemPackages = [
        (pkgs.writeShellScriptBin "forgejo" ''
          cd /
          exec /run/wrappers/bin/sudo -u ${cfg.user} env \
            HOME=${cfg.stateDir} \
            FORGEJO_WORK_DIR=${cfg.stateDir} \
            FORGEJO_CUSTOM=${cfg.customDir} \
            ${lib.getExe cfg.package} "$@"
        '')
      ];

      users = {
        users.${cfg.user} = {
          isSystemUser = true;
          inherit (cfg) group;
          home = cfg.stateDir;
          useDefaultShell = true;
        };
        groups.${cfg.group} = { };
      };
    };
}
