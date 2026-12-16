{ self, ... }:
{
  flake.nixosModules.system.imports = [ self.nixosModules.remoteBuilders ];

  flake.nixosModules.remoteBuilders =
    { config, ... }:
    let
      user = config.preferences.username;

      # ykube's bonfire pool (hosts/bonfire): NixOS VMs in the cluster,
      # reached by their tailnet name (pinned in features/system/
      # tailscale.nix; the tailnet has no MagicDNS). With several copies that
      # one name spreads builds over them, so maxJobs is 4 (each copy's own
      # max-jobs) times the pool's replicas in ykube.
      bonfireReplicas = 1;
    in
    {
      nix.distributedBuilds = true;

      nix.buildMachines = [
        {
          hostName = "bonfire";
          protocol = "ssh-ng";
          sshUser = user;
          sshKey = "/home/${user}/.ssh/id_ed25519";
          system = "x86_64-linux";
          maxJobs = 4 * bonfireReplicas;
          speedFactor = 4;
          supportedFeatures = [
            "nixos-test"
            "benchmark"
            "big-parallel"
            "kvm"
          ];
        }
      ];

      programs.ssh.extraConfig = ''
        Host bonfire
          StrictHostKeyChecking accept-new
          ConnectTimeout 5
      '';

      nix.settings = {
        builders-use-substitutes = true;
        # Fall back to local builds cleanly when off Tailscale / offline.
        fallback = true;
      };
    };
}
