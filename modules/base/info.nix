{ config, ... }:
let
  inherit (config.flake.lib) mkBoolOpt;
in
{
  flake.modules.nixos.base =
    _:

    {
      options.antob.info = {
        laptop = mkBoolOpt false "The system is a laptop.";
      };
    };
}
