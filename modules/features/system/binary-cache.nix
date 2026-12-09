# Tailnet Attic binary cache (deployed via ykube/apps/system/platform/attic).
{ self, ... }:
{
  flake.nixosModules.system.imports = [ self.nixosModules.binaryCache ];

  flake.nixosModules.binaryCache =
    { ... }:
    {
      nix.settings = {
        substituters = [ "https://cache.urosevicvuk.dev/ynix?priority=5" ];
        trusted-public-keys = [
          "ynix:VPR2k/YSbrtzYc/BR6P8cMYNSLodqx+7juUY/V8EFDA="
        ];
        # Don't stall builds when off Tailscale.
        connect-timeout = 5;
      };
    };
}
