{
  # Neovim with a hand-written config using vim.pack (~/Projects/nvim-config),
  # for workstations. Other hosts use neovim-minimal. Notes: docs/neovim-native-config.md
  flake.modules.nixos.neovim =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      user = config.antob.user.name;
      inherit (config.antob.user) group;
      userHome = "/home/${user}";

      # Parsers and queries come from the same nixpkgs nvim-treesitter, so they match.
      treesitter = pkgs.vimPlugins.nvim-treesitter.withPlugins (
        p: with p; [
          bash
          c
          comment
          css
          diff
          dtd
          embedded_template
          git_config
          git_rebase
          gitcommit
          gitignore
          html
          javascript
          jsdoc
          json
          json5
          just
          lua
          luadoc
          luap
          make
          markdown
          markdown_inline
          ninja
          nix
          printf
          python
          query
          regex
          ron
          rst
          ruby
          rust
          sql
          toml
          tsx
          typescript
          vim
          vimdoc
          xml
          yaml
        ]
      );

      # Suffixed to PATH, so project devshells take precedence.
      tools = with pkgs; [
        # LSP
        bash-language-server
        copilot-language-server
        just-lsp
        lua-language-server
        m68k-lsp-server
        marksman
        nixd
        rubocop
        ruby-lsp
        ruff
        taplo
        ty
        typescript
        vscode-langservers-extracted

        # Formatters and linters
        markdown-toc
        markdownlint-cli2
        nixfmt
        prettier
        rubyPackages.erb-formatter
        shfmt
        sqlfluff
        statix
        stylua

        # CLI tools
        deno # peek.nvim
        fd
        git
        lazygit
        ripgrep
      ];

      # lspconfig's tsc config tries tsc, then tsgo (node_modules first, then PATH). Projects
      # often put an older tsc first on PATH (node_modules/.bin, devshells), which has no
      # --lsp, so TypeScript 7 is also exposed as tsgo.
      tsgo = pkgs.runCommandLocal "tsgo" { } ''
        mkdir -p $out/bin
        ln -s ${pkgs.typescript}/bin/tsc $out/bin/tsgo
      '';

      wrapped = pkgs.wrapNeovimUnstable pkgs.neovim-unwrapped {
        wrapRc = false;
        plugins = [
          treesitter
          pkgs.vimPlugins.blink-cmp
        ];
        viAlias = true;
        vimAlias = true;
        wrapperArgs = [
          "--suffix"
          "PATH"
          ":"
          (lib.makeBinPath (tools ++ [ tsgo ]))
        ];
      };
    in
    {
      # Presence of this option tells neovim-minimal to stay out of the way.
      options.antob.neovim.package = lib.mkOption {
        type = lib.types.package;
        default = wrapped;
        description = "The wrapped Neovim package.";
      };

      config = {
        environment.systemPackages = [ config.antob.neovim.package ];

        # Keeps copilot-language-server from creating ~/.copilot.
        environment.sessionVariables.COPILOT_HOME = "$HOME/.local/state/copilot";

        antob.persistence.home.directories = [
          ".local/share/nvim"
          ".local/state/nvim"
          ".config/github-copilot"
        ];

        fileSystems."${userHome}/.config/nvim" = {
          device = "${userHome}/Projects/nvim-config";
          options = [ "bind" ];
          fsType = "none";
        };

        systemd.tmpfiles.rules = [
          "d ${userHome}/.config/nvim 0755 ${user} ${group} -"
          "d ${userHome}/Projects/nvim-config 0755 ${user} ${group} -"
        ];
      };
    };
}
