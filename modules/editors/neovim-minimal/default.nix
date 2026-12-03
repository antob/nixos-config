{ config, ... }:
let
  inherit (config.aspects) homeManager;
in
{
  # Small stock-nixpkgs Neovim for shells, servers, ISOs and Raspberry Pis. Workstations
  # import `neovim` (native nightly config) instead, which makes this a no-op.
  flake.modules.nixos.neovim-minimal =
    { config, lib, ... }:
    {
      config = lib.mkIf (!(config.antob ? neovim)) {
        home-manager.sharedModules = [ homeManager.neovim-minimal ];
      };
    };

  flake.modules.homeManager.neovim-minimal =
    { pkgs, ... }:
    {
      programs.neovim = {
        enable = true;
        viAlias = true;
        vimAlias = true;
        withNodeJs = false;
        withPython3 = false;
        withRuby = false;

        plugins = with pkgs.vimPlugins; [
          catppuccin-nvim
          gitsigns-nvim
          mini-nvim
          oil-nvim
          quicker-nvim
          (nvim-treesitter.withPlugins (
            p: with p; [
              bash
              diff
              json
              lua
              markdown
              markdown_inline
              nix
              toml
              vim
              vimdoc
              yaml
            ]
          ))
        ];

        initLua = builtins.readFile ./_files/init.lua;
      };
    };
}
