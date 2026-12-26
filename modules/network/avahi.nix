{
  flake.modules.nixos.avahi = _: {
    config = {
      services.avahi = {
        enable = true;
        nssmdns4 = true;
        ipv6 = false;
        openFirewall = true;
      };

      antob.persistence.directories = [ "/etc/avahi/services" ];
    };
  };

}
