{ self, ... }: {
  flake.nixosModules.dev.imports = [ self.nixosModules.jj ];

  flake.nixosModules.jj = { ... }: {
    home-manager.sharedModules = [ self.homeModules.jj ];
  };

  flake.homeModules.jj = { pkgs, ... }: {
    programs = {
      jujutsu = {
        enable = true;
        ediff = true;
        settings = {
          user = {
            name = "urosevicvuk";
            email = "vuk23urosevic@gmail.com";
          };

          signing = {
            behavior = "own";
            backend = "ssh";
            key = "~/.ssh/id_ed25519.pub";
            backends.ssh.allowed-signers = "~/.ssh/allowed_signers";
          };

          ui = {
            default-command = "log";
            diff-formatter = [
              "${pkgs.difftastic}/bin/difft"
              "--color=always"
              "$left"
              "$right"
            ];
            paginate = "auto";
            pager = "less -FRX";
          };

          revset-aliases = {
            "closest_bookmark(to)" = "heads(::to & bookmarks())";
          };

          aliases = {
            tug = [
              "bookmark"
              "move"
              "--from"
              "closest_bookmark(@-)"
              "--to"
              "@-"
            ];
          };

          "--scope" = [
            {
              "--when".repositories = [ "~/Projects/uni" ];
              user = {
                name = "vurosevic6422rn";
                email = "vurosevic6422rn@raf.rs";
              };
              signing.key = "~/.ssh/id_ed25519_uni.pub";
            }
          ];
        };
      };
      jjui = {
        enable = true;
      };
    };
  };
}
