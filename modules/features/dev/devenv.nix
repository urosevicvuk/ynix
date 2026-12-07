{ self, ... }: {
  flake.nixosModules.dev.imports = [ self.nixosModules.devenv ];

  flake.nixosModules.devenv = { ... }: {
    # devenv pulls its own nixpkgs (devenv-nixpkgs/rolling) plus prebuilt
    # language toolchains from this cache. Trusting it system-wide means we
    # don't have to make the user a nix trusted-user just so devenv can add it.
    nix.settings = {
      substituters = [ "https://devenv.cachix.org" ];
      trusted-public-keys = [ "devenv.cachix.org-1:w1cLUi8dv3hnoSPGAuibQv+f9TZLr6cv/Hm9XgU50cw=" ];
    };

    home-manager.sharedModules = [ self.homeModules.devenv ];
  };

  flake.homeModules.devenv =
    { pkgs, ... }:
    let
      devenvDirenvrc = pkgs.runCommand "devenv-direnvrc" { } ''
        ${pkgs.devenv}/bin/devenv direnvrc > "$out"
      '';
    in
    {
      # The devenv package also ships the `secretspec` binary, so there's no
      # separate secretspec package (it would collide on bin/secretspec).
      home.packages = [ pkgs.devenv ];

      # Always launch Nushell when invoking `devenv shell` directly.
      home.sessionVariables.DEVENV_SHELL_TYPE = "nu";

      # Activation goes through direnv (`.envrc` -> `use devenv`), not
      # `devenv hook`: direnv changes the current shell in place, so neovim's
      # direnv integration and nushell/zsh all see the same environment.
      # Sourcing devenv's direnvrc globally lets every project's `.envrc` be
      # a single `use devenv` line with zero boilerplate or network fetches.
      programs.direnv.stdlib = ''
        source "${devenvDirenvrc}"
      '';

      # Global secretspec defaults: secrets live in the OS keyring
      # (gnome-keyring via Secret Service) unless a project says otherwise.
      xdg.configFile."secretspec/config.toml".text = ''
        [defaults]
        provider = "keyring"
      '';
    };
}
