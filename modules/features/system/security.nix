{self, ...}: {
  flake.nixosModules.system.imports = [self.nixosModules.security];

  flake.nixosModules.security = {config, ...}: {
    security.pam.services.login.fprintAuth = false;

    security.sudo = {
      wheelNeedsPassword = true;
      # No NOPASSWD rule for nixos-rebuild: `sudo nixos-rebuild --flake <any
      # flake>` is root without a password, and nh doesn't go through it.
      extraRules = [
        {
          users = [config.preferences.username];
          commands = [
            {
              command = "/etc/profiles/per-user/${config.preferences.username}/bin/tailscale";
              options = ["NOPASSWD"];
            }
            {
              command = "/run/current-system/sw/bin/tailscale";
              options = ["NOPASSWD"];
            }
          ];
        }
      ];
    };
  };
}
