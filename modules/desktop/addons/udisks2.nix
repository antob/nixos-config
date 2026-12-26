{
  flake.modules.nixos.udisks2 =
    _:

    {
      config = {
        services.udisks2.enable = true;
      };
    };

}
