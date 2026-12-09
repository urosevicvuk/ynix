{ self, ... }:
{
  flake.nixosModules.server.imports = [ self.nixosModules.buildServer ];

  flake.nixosModules.buildServer =
    {
      config,
      lib,
      ...
    }:
    {
      nix.settings = {
        trusted-users = [ config.preferences.username ];
        # Use all available CPU threads per derivation on build servers.
        cores = 0;
      };

      nix.distributedBuilds = lib.mkForce false;
      nix.buildMachines = lib.mkForce [ ];
    };
}
