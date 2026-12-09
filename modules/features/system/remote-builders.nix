{ self, ... }:
{
  flake.nixosModules.system.imports = [ self.nixosModules.remoteBuilders ];

  flake.nixosModules.remoteBuilders =
    { config, ... }:
    let
      user = config.preferences.username;
      mkBuilder = hostName: {
        inherit hostName;
        protocol = "ssh-ng";
        sshUser = user;
        sshKey = "/home/${user}/.ssh/id_ed25519";
        system = "x86_64-linux";
        maxJobs = 16;
        speedFactor = 4;
        supportedFeatures = [
          "nixos-test"
          "benchmark"
          "big-parallel"
          "kvm"
        ];
      };
    in
    {
      nix.distributedBuilds = true;

      nix.buildMachines = map mkBuilder [
        "firelink1"
        "firelink2"
        "firelink3"
      ];

      programs.ssh.extraConfig = ''
        Host firelink1 firelink2 firelink3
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
