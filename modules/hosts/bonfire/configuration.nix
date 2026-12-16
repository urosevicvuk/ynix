# bonfire: a NixOS VM running inside ykube under KubeVirt (ykube
# apps/system/platform/bonfire). The home for Nix-native work that shouldn't
# be pinned to a firelink: first the Tangled spindle (features/server/
# spindle.nix). It's an ordinary cluster workload, so a node drain
# live-migrates it to another firelink.
#
# Lean on purpose: none of the desktop/`system` bundle, just SSH, Nix and
# sops. Reached only over the tailnet (ykube exposes its SSH as
# bonfire.<tailnet>.ts.net); no Tailscale inside.
#
# First boot (the disk is seeded once, then managed like any other host):
#   1. nix build .#bonfire-image
#        the seed: this config with the spindle off, as it has no secrets yet
#   2. upload it into the VM's disk (ykube apps/system/platform/bonfire has
#      the virtctl image-upload command); the VM boots as soon as it's in
#   3. give bonfire its sops key: its SSH host key, as an age recipient
#        ssh-keyscan -t ed25519 bonfire.<tailnet>.ts.net | ssh-to-age
#      into the secrets/bonfire rule in infra/sops.nix, rebuild your machine
#      so .sops.yaml updates, then create the spindle's secrets:
#        sops secrets/bonfire/spindle.yaml   (keys: see spindle.nix)
#   4. deploy; the spindle turns on because secrets/bonfire/spindle.yaml
#      exists now (git add it first, flakes only see tracked files)
#        nixos-rebuild switch --flake .#bonfire \
#          --target-host vyke@bonfire.<tailnet>.ts.net --sudo
# After that, only step 4. If the VM is ever rebuilt from a fresh seed, it
# has a new host key: redo step 3 (sops updatekeys).
{
  self,
  inputs,
  lib,
  ...
}: let
  spindleSecrets = ../../../secrets/bonfire/spindle.yaml;
in {
  flake.nixosConfigurations.bonfire = inputs.nixpkgs.lib.nixosSystem {
    modules = [self.nixosModules.bonfire];
  };

  flake.nixosModules.bonfire = {
    lib,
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
    networking.hostName = "bonfire";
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
    # (nixos-rebuild --target-host --sudo) need sudo without one.
    security.sudo.wheelNeedsPassword = false;

    nix = {
      channel.enable = false;
      settings = {
        experimental-features = ["nix-command" "flakes"];
        trusted-users = [user];
        auto-optimise-store = true;
        # The attic cache by its in-cluster Service (cache.urosevicvuk.dev is
        # tailnet-only, and bonfire isn't on the tailnet).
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

    ynix.spindle = {
      # Turns on once bonfire's secrets exist (step 3 above).
      enable = builtins.pathExists spindleSecrets;
      sopsFile = spindleSecrets;
      # bonfire has 16 vCPUs / 48 GiB (ykube's VirtualMachine); the rest is
      # for bonfire itself and nixery containers.
      microvm = {
        vcpus = 12;
        memoryMiB = 32768;
      };
    };
  };

  perSystem = {system, ...}: {
    packages = lib.optionalAttrs (system == "x86_64-linux") {
      # The seed disk: bonfire with the spindle off (no secrets yet).
      bonfire-image =
        (self.nixosConfigurations.bonfire.extendModules {
          modules = [{ynix.spindle.enable = lib.mkForce false;}];
        }).config.system.build.image;
    };
  };
}
