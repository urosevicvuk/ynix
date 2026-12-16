# bonfire: the NixOS VMs of ykube's bonfire pool (apps/system/platform/
# bonfire), running inside the cluster under KubeVirt. One config for every
# copy (bonfire-0, bonfire-1, ...): the cluster's Nix remote builders.
# Builds are offloaded here over SSH (features/system/remote-builders.nix),
# and everything a copy builds is pushed to attic's `ynix` cache, which every
# machine substitutes from. Copies are disposable: a drain live-migrates
# them, and a new one is a clone of the seed image that finds its own
# secrets.
#
# Secrets come from Kubernetes, not sops: ykube mounts Secret `bonfire` into
# every copy as a read-only disk (serial bonfire-secrets), and
# bonfire-secrets.service copies them into /run/bonfire:
#   ssh_host_ed25519_key   the pool's shared SSH host key
#   attic_token            pull+push on attic's `ynix` cache
#
# First boot:
#   1. nom build '.#bonfire-image'
#   2. upload it as ykube's seed disk (apps/system/platform/bonfire/seed.yaml
#      has the virtctl command); the pool clones it and boots
# Deploy changes to each copy, reached through the Kubernetes API
# (features/dev/kube.nix has the SSH setup for bonfire-N):
#   nh os switch . -H bonfire --target-host vyke@bonfire-0 --ask
#
# Parked: _executor.nix makes a copy a Tangled spindle executor too (needs
# the tangled-k8s flake input; full setup on branch feat/bonfire).
{
  self,
  inputs,
  lib,
  ...
}: let
  secretsMount = "/run/bonfire/disk";
  runDir = "/run/bonfire";
  attic = "http://attic.attic.svc.cluster.local:8080";
in {
  flake.nixosConfigurations.bonfire = inputs.nixpkgs.lib.nixosSystem {
    modules = [self.nixosModules.bonfire];
  };

  flake.nixosModules.bonfire = {
    lib,
    pkgs,
    modulesPath,
    ...
  }: let
    user = "vyke";
  in {
    imports = [
      # KubeVirt guest: virtio, QEMU guest agent, serial console (virtctl
      # console), BIOS GRUB on /dev/vda, root grows to fill the disk.
      (modulesPath + "/virtualisation/kubevirt.nix")
    ];

    nixpkgs.hostPlatform = "x86_64-linux";
    # Empty: each copy takes its VM name (bonfire-N) from KubeVirt's DHCP.
    networking.hostName = "";
    time.timeZone = "Europe/Belgrade";
    system.stateVersion = "26.11";
    image.baseName = "bonfire";

    # Nothing feeds it cloud-init data: users and keys are in this config.
    services.cloud-init.enable = lib.mkForce false;

    # Nested KVM, for builds that boot VMs (NixOS tests, the `kvm` system
    # feature); the VM asks for vmx.
    boot.kernelModules = ["kvm-intel"];

    # --- Secrets from the Kubernetes disk -----------------------------------

    fileSystems.${secretsMount} = {
      device = "/dev/disk/by-id/virtio-bonfire-secrets";
      fsType = "iso9660";
      options = ["ro" "nofail" "x-systemd.device-timeout=60s"];
    };

    systemd.services.bonfire-secrets = {
      description = "Copy this bonfire's secrets from the Kubernetes disk";
      wantedBy = ["multi-user.target"];
      before = ["sshd.service" "attic-push.service"];
      unitConfig.RequiresMountsFor = secretsMount;
      serviceConfig = {
        Type = "oneshot";
        RemainAfterExit = true;
      };
      path = [pkgs.coreutils];
      script = ''
        set -eu
        disk=${secretsMount}
        install -d -m 0700 ${runDir}
        install -m 0600 "$disk/ssh_host_ed25519_key" ${runDir}/ssh_host_ed25519_key
        install -m 0400 "$disk/attic_token" ${runDir}/attic-token
      '';
    };

    # --- Access ------------------------------------------------------------

    services.openssh = {
      enable = true;
      # The pool's shared host key, not one generated per copy.
      hostKeys = [
        {
          path = "${runDir}/ssh_host_ed25519_key";
          type = "ed25519";
        }
      ];
      settings = {
        PasswordAuthentication = false;
        KbdInteractiveAuthentication = false;
        PermitRootLogin = "no";
        AllowUsers = [user];
      };
    };
    systemd.services.sshd = {
      after = ["bonfire-secrets.service"];
      wants = ["bonfire-secrets.service"];
    };

    users.mutableUsers = false;
    users.users.root.hashedPassword = "!";
    users.users.${user} = {
      isNormalUser = true;
      extraGroups = ["wheel" "kvm"];
      # Same key as features/system/ssh.nix; also what remote builds log in with.
      openssh.authorizedKeys.keys = [
        "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAINQpgKiftVTzqkfu6zbRpvZFtWZH/HBQSj6DhuVvVRul vuk23urosevic@gmail.com"
      ];
    };
    # Key-only logins, tailnet/API-only SSH, no password to type: deploys
    # (nh os switch --target-host) need sudo without one.
    security.sudo.wheelNeedsPassword = false;

    # nh diffs the new system against the running one with dix on the target.
    environment.systemPackages = [pkgs.dix pkgs.attic-client];

    # --- Nix ---------------------------------------------------------------

    nix = {
      channel.enable = false;
      settings = {
        experimental-features = ["nix-command" "flakes"];
        # Remote builds log in as this user and may hand over unsigned paths.
        trusted-users = [user];
        auto-optimise-store = true;
        # 40 vCPUs, 32 GiB: at most 4 builds at once, 10 cores each, so a
        # wide rebuild fills the CPUs without running out of memory.
        max-jobs = 4;
        cores = 10;
        system-features = ["nixos-test" "benchmark" "big-parallel" "kvm"];
        # The attic cache by its in-cluster Service (cache.urosevicvuk.dev is
        # tailnet-only, and the bonfires aren't on the tailnet).
        substituters = [
          "https://cache.nixos.org?priority=10"
          "${attic}/ynix?priority=5"
        ];
        trusted-public-keys = [
          "ynix:VPR2k/YSbrtzYc/BR6P8cMYNSLodqx+7juUY/V8EFDA="
        ];
        fallback = true;
      };
      gc = {
        automatic = true;
        dates = "weekly";
        options = "--delete-older-than 14d";
      };
    };

    # Everything that lands in this copy's store (what it builds, and what
    # remote builds hand it) goes to attic's `ynix` cache. Paths
    # cache.nixos.org already has are skipped (attic's upstream filter).
    systemd.services.attic-push = {
      description = "Push new store paths to attic's ynix cache";
      wantedBy = ["multi-user.target"];
      after = ["network-online.target" "nix-daemon.service" "bonfire-secrets.service"];
      wants = ["network-online.target"];
      requires = ["bonfire-secrets.service"];
      environment.HOME = "/var/lib/attic-push";
      serviceConfig = {
        StateDirectory = "attic-push";
        Restart = "always";
        RestartSec = 10;
      };
      path = [pkgs.attic-client];
      script = ''
        attic login --set-default ykube ${attic} "$(cat ${runDir}/attic-token)"
        exec attic watch-store ykube:ynix
      '';
    };

    services.journald.settings.Journal.SystemMaxUse = "2G";
  };

  perSystem = {system, ...}: {
    packages = lib.optionalAttrs (system == "x86_64-linux") {
      # The seed disk: the full config. It holds no secrets (those come from
      # the Kubernetes disk), so every copy boots ready.
      bonfire-image = self.nixosConfigurations.bonfire.config.system.build.image;
    };
  };
}
