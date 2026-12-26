{
  flake.modules.nixos.time =
    _:

    {
      config = {
        time.timeZone = "Europe/Stockholm";
      };
    };

}
