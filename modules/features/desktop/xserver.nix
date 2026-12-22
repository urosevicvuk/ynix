# X server + keyboard layout for the graphical hosts. Lived in system/locale.nix
# until 2026-12, which turned on X11 and LightDM on the headless firelinks too.
{self, ...}: {
  flake.nixosModules.desktop.imports = [self.nixosModules.xserver];

  flake.nixosModules.xserver = {...}: {
    services.xserver = {
      enable = true;
      xkb = {
        layout = "us,rs,rs";
        variant = ",latinyz,yz";
        options = "grp:alt_space_toggle";
      };
    };
  };
}
