{self, ...}: {
  flake.nixosModules.dev.imports = [self.nixosModules.devenv];

  flake.nixosModules.devenv = {...}: {
    # devenv pulls its own nixpkgs (devenv-nixpkgs/rolling) plus prebuilt
    # language toolchains from this cache. Trusting it system-wide means we
    # don't have to make the user a nix trusted-user just so devenv can add it.
    nix.settings = {
      substituters = ["https://devenv.cachix.org"];
      trusted-public-keys = ["devenv.cachix.org-1:w1cLUi8dv3hnoSPGAuibQv+f9TZLr6cv/Hm9XgU50cw="];
    };

    home-manager.sharedModules = [self.homeModules.devenv];
  };

  flake.homeModules.devenv = {pkgs, ...}: {
    # The devenv package also ships the `secretspec` binary, so there's no
    # separate secretspec package (it would collide on bin/secretspec).
    home.packages = [pkgs.devenv];

    # Activation goes through direnv (`.envrc` -> `use devenv`), not
    # `devenv hook`: direnv changes the current shell in place, so neovim's
    # direnv integration and nushell/zsh all see the same environment.

    # Global secretspec defaults: secrets live in the OS keyring
    # (gnome-keyring via Secret Service) unless a project says otherwise.
    xdg.configFile."secretspec/config.toml".text = ''
      [defaults]
      provider = "keyring"
    '';
  };
}
