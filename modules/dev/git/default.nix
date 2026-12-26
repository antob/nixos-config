{ config, ... }:
let
  inherit (config.flake.lib) mkOpt enabled;
  inherit (config.aspects) homeManager;
in
{
  flake.modules.nixos.git =
    {
      config,
      pkgs,
      lib,
      ...
    }:

    with lib;
    let
      # gpg = config.antob.gpg;
      inherit (config.antob) user;
    in
    {
      options.antob.git = with types; {
        userName = mkOpt types.str user.fullName "The name to configure git with.";
        userEmail = mkOpt types.str user.email "The email to configure git with.";
        signingKey = mkOpt types.str "tobias.lindholm@antob.se" "The key ID to sign commits with.";
        dirEmails = mkOpt (types.attrsOf types.str) { } "Git email per directory, keyed by gitdir prefix.";
      };

      config = {
        home-manager.sharedModules = [ homeManager.git ];

        environment.systemPackages = with pkgs; [
          git
          gitui
          lazygit
          delta
        ];

        antob.persistence.home.directories = [ ".local/state/lazygit" ];

        environment.shellAliases = {
          gl = "git hist";
          gb = "git branch";
          gco = "git checkout";
          gc = "git commit --verbose";
          gca = "git commit --verbose --all";
          gd = "git diff";
          gp = "git push";
          gst = "git status";
          gw = "git worktree";
          gg = "lazygit";
        };
      };
    };

  flake.modules.homeManager.git =
    {
      config,
      osConfig,
      lib,
      pkgs,
      ...
    }:
    with lib;
    let
      cfg = osConfig.antob.git;
      inherit (osConfig.lib.stylix) colors;
      # Blend `pct`% of colour b into colour a (diff line backgrounds).
      mix =
        a: b: pct:
        concatMapStrings
          (
            ch:
            let
              x = toInt colors."${a}-rgb-${ch}";
              y = toInt colors."${b}-rgb-${ch}";
            in
            fixedWidthString 2 "0" (toLower (toHexString ((x * (100 - pct) + y * pct) / 100)))
          )
          [
            "r"
            "g"
            "b"
          ];
    in
    {

      xdg.configFile."lazygit/config.yml".text = /* yaml */ ''
        gui:
          showFileTree: false
          showRandomTip: false
          showCommandLog: false
          nerdFontsVersion: "3"
          border: single
          theme:
            selectedLineBgColor:
              - "#${colors.base02}"
            inactiveBorderColor:
              - "#${colors.base02}"
        git:
          autoFetch: false
          overrideGpg: true
          diffRenderers:
            - command: delta --dark --paging=never
        update:
          method: never
        promptToReturnFromSubprocess: false
      '';

      programs = {
        # Same palette as the Neovim colorscheme (catppuccin-mocha).
        bat.themes."Catppuccin Mocha" = {
          src = "${
            pkgs.catppuccin.override {
              variant = "mocha";
              themeList = [ "bat" ];
            }
          }/bat";
          file = "Catppuccin Mocha.tmTheme";
        };

        git = {
          enable = true;
          lfs = enabled;

          includes = mapAttrsToList (dir: email: {
            condition = "gitdir:${dir}";
            contents.user.email = email;
          }) cfg.dirEmails;

          signing = {
            key = cfg.signingKey;
            format = "openpgp";
            signByDefault = mkIf config.services.gpg-agent.enable true;
          };

          settings = {
            user = {
              name = cfg.userName;
              email = cfg.userEmail;
            };

            alias.hist = "log --graph --pretty=format:'%Cred%h %cd%Creset |%C(yellow)%d%Creset %s %Cgreen(%cr) %C(bold blue)<%an>%Creset' --abbrev-commit --date=short";

            init = {
              defaultBranch = "main";
            };
            pull = {
              rebase = true;
            };
            push = {
              autoSetupRemote = true;
            };
            core = {
              whitespace = "trailing-space,space-before-tab";
              editor = "nvim";
              excludesfile = "~/.gitexcludes";
              pager = "delta";
            };
            merge = {
              conflictstyle = "zdiff3";
            };
            credential = {
              helper = "cache";
            };
            interactive = {
              diffFilter = "delta --color-only";
            };
            delta = {
              navigate = true; # use n and N to move between diff sections
              syntax-theme = "Catppuccin Mocha";

              features = "side-by-side line-numbers decorations";
              plus-style = "syntax '#${mix "base00" "base0B" 20}'";
              minus-style = "syntax '#${mix "base00" "base08" 20}'";
              plus-emph-style = "syntax '#${mix "base00" "base0B" 28}'";
              minus-emph-style = "syntax '#${mix "base00" "base08" 28}'";

              decorations = {
                commit-decoration-style = "yellow ul ol";
                file-style = "yellow";
                file-decoration-style = "yellow ul";
                hunk-header-file-style = "yellow";
                hunk-header-line-number-style = "yellow";
                hunk-header-decoration-style = "#${colors.base03} ul";
                file-added-label = "added: ";
                file-copied-label = "copied: ";
                file-modified-label = "modified: ";
                file-removed-label = "removed: ";
                file-renamed-label = "renamed: ";
              };

              line-numbers = {
                line-numbers-left-style = "#${colors.base03}";
                line-numbers-right-style = "#${colors.base03}";
              };
            };
          };

          attributes = [
            "*.c     diff=cpp"
            "*.h     diff=cpp"
            "*.c++   diff=cpp"
            "*.h++   diff=cpp"
            "*.cpp   diff=cpp"
            "*.hpp   diff=cpp"
            "*.cc    diff=cpp"
            "*.hh    diff=cpp"
            "*.m     diff=objc"
            "*.mm    diff=objc"
            "*.cs    diff=csharp"
            "*.css   diff=css"
            "*.html  diff=html"
            "*.xhtml diff=html"
            "*.ex    diff=elixir"
            "*.exs   diff=elixir"
            "*.go    diff=golang"
            "*.php   diff=php"
            "*.pl    diff=perl"
            "*.py    diff=python"
            "*.md    diff=markdown"
            "*.rb    diff=ruby"
            "*.rake  diff=ruby"
            "*.rs    diff=rust"
            "*.lisp  diff=lisp"
            "*.el    diff=lisp"
          ];
        };

        zsh.initContent = mkIf config.programs.fzf.enable (
          mkOrder 200 ''
            source ${pkgs.fzf-git-sh}/share/fzf-git-sh/fzf-git.sh
          ''
        );
      };

      home.file = {
        ".gitexcludes".source = ./_files/.gitexcludes;
      };
    };

}
