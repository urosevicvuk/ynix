# Tangled spindle: the CI runner for repos on the knot in ykube
# (apps/system/platform/tangled). Each workflow (.tangled/workflows/*.yml in
# a repo) runs either in its own NixOS microVM under KVM (`engine: microvm`)
# or in a Docker container built by nixery (`engine: nixery`).
#
# Runs on bonfire1 (hosts/bonfire), a NixOS VM under KubeVirt: microVMs there
# are nested VMs (the firelinks have kvm_intel nested=1), and Docker is
# harmless because bonfire1 isn't a Kubernetes node.
#
# Reached as https://spindle.urosevicvuk.dev through ykube's public gateway
# (ykube apps/system/platform/bonfire).
#
# Secrets, from sops (`sopsFile`, encrypted to the host's SSH host key):
#   signing_key    EC P-256 key behind did:web:spindle.urosevicvuk.dev. The
#                  spindle never generates it, and a new one changes the
#                  identity tangled.org verified: it lives only in sops.
#                    openssl ecparam -name prime256v1 -genkey -noout
#   owner          your DID; the owner may run CI while admission is closed
#   contact_email  the published operator contact
# Owner and email aren't secret, just kept out of git like the knot's (ykube
# kv/tangled/knot). systemd lets EnvironmentFile= override Environment=, so
# they win over the empty owner/email below.
#
# After the first start: tangled.org/settings/spindles -> add
# spindle.urosevicvuk.dev, then "retry" until it verifies.
{inputs, ...}: {
  flake.nixosModules.spindle = {
    config,
    lib,
    pkgs,
    ...
  }: let
    cfg = config.ynix.spindle;
    tangled = inputs.tangled.packages.${pkgs.stdenv.hostPlatform.system};
    secret = key: {
      inherit (cfg) sopsFile;
      inherit key;
      mode = "0400";
    };
  in {
    imports = [inputs.tangled.nixosModules.spindle];

    options.ynix.spindle = {
      enable = lib.mkEnableOption "the Tangled spindle CI runner";
      sopsFile = lib.mkOption {
        type = lib.types.path;
        description = "sops file with signing_key, owner and contact_email.";
      };
      microvm = {
        vcpus = lib.mkOption {
          type = lib.types.int;
          description = "vCPUs all running microVMs may declare together.";
        };
        memoryMiB = lib.mkOption {
          type = lib.types.int;
          description = "Memory (MiB) all running microVMs may declare together.";
        };
      };
    };

    config = lib.mkIf cfg.enable {
      sops.secrets = {
        "spindle/signing-key" = secret "signing_key";
        "spindle/owner" = secret "owner";
        "spindle/contact-email" = secret "contact_email";
      };
      sops.templates."spindle.env" = {
        mode = "0400";
        content = ''
          SPINDLE_SERVER_OWNER=${config.sops.placeholder."spindle/owner"}
          SPINDLE_CONTACT_EMAIL=${config.sops.placeholder."spindle/contact-email"}
        '';
      };

      services.tangled.spindle = {
        enable = true;

        server = {
          hostname = "spindle.urosevicvuk.dev";
          listenAddr = "0.0.0.0:6555";
          owner = ""; # SPINDLE_SERVER_OWNER from spindle.env
          admission = "closed"; # only the owner (and its allow-list) runs CI
          maxJobCount = 2;
        };
        contact.email = ""; # SPINDLE_CONTACT_EMAIL from spindle.env
        keyPath = config.sops.secrets."spindle/signing-key".path;
        environmentFile = config.sops.templates."spindle.env".path;
        # Workflow logs on local disk (/var/log/spindle), not S3; as upstream's
        # quick start.
        artifactStores.s3.bucket = "";

        pipelines = {
          workflowTimeout = "30m";
          # A ceiling for all microVMs together, so CI can't starve the host.
          microvm.limits.total = {
            inherit (cfg.microvm) vcpus memoryMiB;
          };
          # Guests substitute from these instead of building (they replace
          # cache.nixos.org, so it's listed too). The attic cache is reached
          # by its in-cluster Service; a guest that can't resolve it skips it.
          nixCache = {
            readUrls = [
              "https://cache.nixos.org"
              "http://attic.attic.svc.cluster.local:8080/ynix"
            ];
            trustedPublicKeys = [
              "cache.nixos.org-1:6NCHdD59X431o0gWypbMrAURkbJ16ZPMQFGspcDShjY="
              "ynix:VPR2k/YSbrtzYc/BR6P8cMYNSLodqx+7juUY/V8EFDA="
            ];
          };
        };
      };

      # The `nixos` microVM image (pipelines.microvm.defaultImage). Workflows
      # can ask for another with `image:`; add its package here first.
      systemd.tmpfiles.rules = [
        "L+ /var/lib/spindle/images/nixos - - - - ${tangled.spindle-nixos-image}"
      ];

      # The module turns Docker on for nixery; its images pile up otherwise.
      virtualisation.docker.autoPrune = {
        enable = true;
        dates = "weekly";
      };

      networking.firewall.allowedTCPPorts = [6555];
    };
  };
}
