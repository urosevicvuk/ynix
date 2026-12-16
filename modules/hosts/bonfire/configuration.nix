# bonfire1/2/3: NixOS VMs running inside ykube under KubeVirt (ykube
# apps/system/platform/bonfire), one per firelink. The home for Nix-native
# work that shouldn't be pinned to a host: the Tangled spindle on bonfire1
# (features/server/spindle.nix), Nix builds on all three. They're ordinary
# cluster workloads, so a node drain live-migrates its bonfire elsewhere.
#
# Lean on purpose: none of the desktop/`system` bundle, just SSH, Nix and
# sops. Reached only over the tailnet (ykube exposes each one's SSH as
# bonfireN.<tailnet>.ts.net); no Tailscale inside.
#
# First boot (the disks are seeded once, then managed like any other host):
#   1. nom build '.#bonfire-image'
#        the seed: the shared config below, no host name, no secrets
#   2. upload it as ykube's seed disk (apps/system/platform/bonfire/seed.yaml
#      has the virtctl command); the three VMs get clones of it and boot
#   3. give each bonfire its sops key: its SSH host key, as an age recipient
#        ssh-keyscan -t ed25519 bonfireN.<tailnet>.ts.net | ssh-to-age
#      into the secrets/bonfire rule in infra/sops.nix, rebuild your machine
#      so .sops.yaml updates, then create the spindle's secrets:
#        sops secrets/bonfire/spindle.yaml   (keys: see spindle.nix)
#      (or `sops updatekeys secrets/bonfire/spindle.yaml` once it exists)
#   4. deploy each; the spindle turns on (bonfire1) because
#      secrets/bonfire/spindle.yaml exists now (git add it first, flakes only
#      see tracked files)
#        nh os switch . -H bonfireN \
#          --target-host vyke@bonfireN.<tailnet>.ts.net --ask
# After that, only step 4. If a bonfire's disk is ever re-cloned from the
# seed, it has a new host key: redo step 3 for it (sops updatekeys).
{
  self,
  inputs,
  lib,
  ...
}: let
  spindleSecrets = ../../../secrets/bonfire/spindle.yaml;

  mkBonfire = name: extra:
    inputs.nixpkgs.lib.nixosSystem {
      modules = [
        self.nixosModules.bonfire
        {networking.hostName = name;}
        extra
      ];
    };
in {
  flake.nixosConfigurations = {
    bonfire1 = mkBonfire "bonfire1" {
      ynix.spindle = {
        # Turns on once the spindle's secrets exist (step 3 above).
        enable = builtins.pathExists spindleSecrets;
        sopsFile = spindleSecrets;
        # bonfire1 has 32 vCPUs / 64 GiB (ykube's VirtualMachine); the rest
        # is for bonfire1 itself, builds and nixery containers.
        microvm = {
          vcpus = 24;
          memoryMiB = 49152;
        };
      };
    };
    bonfire2 = mkBonfire "bonfire2" {};
    bonfire3 = mkBonfire "bonfire3" {};
  };

  # What every bonfire shares; the seed image is this alone.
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
      inputs.sops-nix.nixosModules.sops
      self.nixosModules.spindle
    ];

    nixpkgs.hostPlatform = "x86_64-linux";
    networking.hostName = lib.mkDefault "bonfire";
    time.timeZone = "Europe/Belgrade";
    system.stateVersion = "26.11";
    image.baseName = "bonfire";

    # Nothing feeds it cloud-init data: users and keys are in this config.
    # KubeVirt's masquerade network hands out the address over DHCP.
    services.cloud-init.enable = lib.mkForce false;

    # Nested KVM for the spindle's microVMs (the VM asks for vmx).
    boot.kernelModules = ["kvm-intel"];

    services.openssh = {
      enable = true;
      settings = {
        PasswordAuthentication = false;
        KbdInteractiveAuthentication = false;
        PermitRootLogin = "no";
        AllowUsers = [user];
      };
    };

    users.mutableUsers = false;
    users.users.root.hashedPassword = "!";
    users.users.${user} = {
      isNormalUser = true;
      extraGroups = ["wheel" "kvm"];
      # Same key as features/system/ssh.nix.
      openssh.authorizedKeys.keys = [
        "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAINQpgKiftVTzqkfu6zbRpvZFtWZH/HBQSj6DhuVvVRul vuk23urosevic@gmail.com"
      ];
    };
    # Key-only logins, tailnet-only SSH, no password to type: deploys
    # (nh os switch --target-host) need sudo without one.
    security.sudo.wheelNeedsPassword = false;

    # nh diffs the new system against the running one with dix on the target.
    environment.systemPackages = [pkgs.dix];

    nix = {
      channel.enable = false;
      settings = {
        experimental-features = ["nix-command" "flakes"];
        trusted-users = [user];
        auto-optimise-store = true;
        # The attic cache by its in-cluster Service (cache.urosevicvuk.dev is
        # tailnet-only, and the bonfires aren't on the tailnet).
        substituters = [
          "https://cache.nixos.org?priority=10"
          "http://attic.attic.svc.cluster.local:8080/ynix?priority=5"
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

    services.journald.settings.Journal.SystemMaxUse = "2G";

    sops = {
      age.sshKeyPaths = ["/etc/ssh/ssh_host_ed25519_key"];
      defaultSopsFormat = "yaml";
    };
  };

  perSystem = {system, ...}: {
    packages = lib.optionalAttrs (system == "x86_64-linux") {
      # The seed disk: the shared config only (host name "bonfire", no
      # secrets). Each clone becomes bonfire1/2/3 on its first deploy.
      bonfire-image =
        (inputs.nixpkgs.lib.nixosSystem {
          modules = [self.nixosModules.bonfire];
        }).config.system.build.image;
    };
  };
}
