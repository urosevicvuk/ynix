{
  self,
  inputs,
  ...
}:
{
  flake.nixosModules.system.imports = [ self.nixosModules.nix ];

  flake.nixosModules.nix = { config, ... }: {
    nixpkgs.config = {
      allowUnfree = true;

      permittedInsecurePackages = [
        "electron-39.8.10"
        "electron-40.10.5"
      ];
    };

    nix = {
      nixPath = [ "nixpkgs=${inputs.nixpkgs}" ];
      channel.enable = false;
      registry.ynix.to = {
        type = "github";
        owner = "urosevicvuk";
        repo = "ynix";
      };
      extraOptions = "warn-dirty = false";
      settings = {
        auto-optimise-store = true;
        experimental-features = [
          "nix-command"
          "flakes"
        ];
        substituters = [
          "https://cache.nixos.org?priority=10"
          "https://nix-community.cachix.org"
          "https://numtide.cachix.org"
          "https://deadlock-mod-manager.cachix.org"
        ];
        trusted-public-keys = [
          "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
          "numtide.cachix.org-1:2ps1kLBUWjxIneOy1Ik6cQjb41X0iXVXeHigGmycPPE="
          "deadlock-mod-manager.cachix.org-1:wUjtzL6yN2i9zTq1YrXHBr0mx3LP7tBGsosk3N+/A/M="
        ];
      };
      gc = {
        automatic = true;
        persistent = true;
        dates = "weekly";
        options = "--delete-older-than 7d";
      };
    };
    programs.nh = {
      enable = true;
      flake = config.preferences.configDirectory;
    };
    system.autoUpgrade = {
      enable = false;
      dates = "04:00";
      flake = config.preferences.configDirectory;
      flags = [
        "--update-input"
        "nixpkgs"
        "--commit-lock-file"
      ];
      allowReboot = false;
    };

    home-manager.sharedModules = [ self.homeModules.nix ];
  };

  flake.homeModules.nix = { pkgs, ... }: {
    home.packages = with pkgs; [
      attic-client
      nix-diff
      nix-fast-build
      nix-output-monitor
      nix-tree
      nvd
    ];

    programs = {
      nix-search-tv = {
        enable = true;
      };

      nix-index = {
        enable = true;
        enableNushellIntegration = true;
        enableZshIntegration = true;
      };
    };
  };
}
