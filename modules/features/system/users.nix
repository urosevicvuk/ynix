{self, ...}: {
  flake.nixosModules.system.imports = [self.nixosModules.users];

  flake.nixosModules.users = {
    pkgs,
    config,
    ...
  }: {
    users = {
      defaultUserShell = pkgs.bashInteractive;
      users.${config.preferences.username} = {
        isNormalUser = true;
        description = "${config.preferences.username}";
        extraGroups = [
          "networkmanager"
          "wheel"
          "input"
          "libvirtd"
          "kvm"
        ];
      };
    };
  };
}
