{
  self,
  inputs,
  ...
}: {
  flake.nixosModules.stylix = {
    lib,
    pkgs,
    config,
    ...
  }: let
    theme = config.theme.active;
  in {
    imports = [inputs.stylix.nixosModules.stylix];

    # Stylix master still says release "26.11" while nixos-unstable is 27.05,
    # and two of its targets set options that have since been renamed (nvf's
    # lualine.theme, HM's river.settings). Drop these once Stylix catches up:
    #   - release checks: master *is* the right branch for unstable;
    #   - nvf: we mkForce the nvf theme + lualine theme anyway (neovim/core.nix,
    #     neovim/ui.nix), so the target only produced the warning;
    #   - river: not used.
    config.stylix.enableReleaseChecks = false;
    config.home-manager.sharedModules = [
      {
        stylix.enableReleaseChecks = false;
        stylix.targets.nvf.enable = false;
        stylix.targets.river.enable = false;
      }
    ];

    config.stylix = {
      enable = true;

      targets.qt = {
        enable = true;
        platform = "qtct";
      };

      base16Scheme = lib.filterAttrs (n: _: builtins.match "base0[0-9A-F]" n != null) theme;

      cursor = {
        package = pkgs.bibata-cursors;
        name = "Bibata-Modern-Ice";
        size = 24;
      };

      fonts = {
        monospace = {
          package = pkgs.nerd-fonts.jetbrains-mono;
          name = "Jetbrains Mono Nerd Font";
        };
        sansSerif = {
          package = inputs.apple-fonts.packages.${pkgs.stdenv.hostPlatform.system}.sf-pro-nerd;
          name = "SFProDisplay Nerd Font";
        };
        serif = {
          package = inputs.apple-fonts.packages.${pkgs.stdenv.hostPlatform.system}.sf-pro-nerd;
          name = "SFProDisplay Nerd Font";
        };
        emoji = {
          package = pkgs.noto-fonts-color-emoji;
          name = "Noto Color Emoji";
        };
        sizes = {
          applications = 13;
          desktop = 13;
          popups = 13;
          terminal = 13;
        };
      };

      polarity = theme.stylix-polarity;
      image =
        pkgs.runCommand "optimized-wallpaper.jpg"
        {
          buildInputs = [pkgs.imagemagick];
        }
        ''
          ${pkgs.imagemagick}/bin/convert ${
            pkgs.fetchurl {
              url = theme.stylix-wallpaper-url;
              sha256 = theme.stylix-wallpaper-hash;
            }
          } -resize 2880x1920^ -gravity center -extent 2880x1920 -quality 92 $out
        '';
    };
  };
}
