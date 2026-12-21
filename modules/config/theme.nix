{
  self,
  lib,
  ...
}: {
  # One entry per file in ./themes/, merged into self.theme
  options.flake.theme = lib.mkOption {
    type = lib.types.lazyAttrsOf lib.types.attrs;
    default = {};
    description = "Available color themes, keyed by name";
  };

  config.flake.homeModules.theme = {lib, ...}: {
    options.theme.active = lib.mkOption {
      type = lib.types.attrs;
      description = "Active theme attrset (set by nixos module)";
    };
  };

  config.flake.nixosModules.system.imports = [self.nixosModules.theme];

  config.flake.nixosModules.theme = {config, lib, ...}: let
    themeName = config.preferences.theme;
    activeTheme =
      self.theme.${themeName}
      or (throw "Unknown theme '${themeName}' - add it to modules/config/themes/");
  in {
    options.theme.active = lib.mkOption {
      type = lib.types.attrs;
      description = "Active theme attrset resolved from preferences.theme";
    };

    config = {
      theme.active = activeTheme;
      home-manager.sharedModules = [self.homeModules.theme];
      home-manager.users.${config.preferences.username}.theme.active = activeTheme;
    };
  };
}
