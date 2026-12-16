# PARKED (not imported: import-tree skips `_` files). Makes every bonfire
# copy a Tangled spindle executor for the mill in ykube (parked there in
# apps/archive/system/spindle-mill). The complete, evaluated setup is on
# branch feat/bonfire; this is the part to merge into configuration.nix.
#
# To use it:
#   - flake.nix: tangled-k8s.url = "github:urosevicvuk/tangled-k8s";
#   - import inputs.tangled-k8s.nixosModules.executor and this module's
#     settings into flake.nixosModules.bonfire;
#   - bonfire-secrets.service also copies, from ykube's secrets disk, this
#     copy's executor token (key = its VM name, bonfire-N) to
#     /run/bonfire/executor-token, and writes /run/bonfire/spindle.env:
#       AWS_ACCESS_KEY_ID / AWS_SECRET_ACCESS_KEY   (the CI bucket's)
#       AWS_ENDPOINT_URL_S3=http://rook-ceph-rgw-ceph-objectstore.rook-ceph.svc:80
#       AWS_S3_USE_PATH_STYLE=true
#       AWS_REGION=us-east-1
_: let
  runDir = "/run/bonfire";
  attic = "http://attic.attic.svc.cluster.local:8080";
in {
  tangled-k8s.executor = {
    enable = true;
    millUrl = "ws://spindle.tangled.svc.cluster.local:6555/mill";
    tokenFile = "${runDir}/executor-token";
    artifactBucket = "spindle-artifacts";
    environmentFile = "${runDir}/spindle.env";
    seats = 4;
  };

  services.tangled.spindle = {
    server.hostname = "spindle.urosevicvuk.dev";
    pipelines = {
      workflowTimeout = "30m";
      # All CI microVMs together, next to 4 Nix builds in 32 GiB.
      microvm.limits.total = {
        vcpus = 16;
        memoryMiB = 16384; # 4 workflows at the nixos image's 4 GiB
      };
      nixCache = {
        attic.url = attic;
        readUrls = [
          "https://cache.nixos.org"
          "${attic}/ynix"
        ];
        trustedPublicKeys = [
          "cache.nixos.org-1:6NCHdD59X431o0gWypbMrAURkbJ16ZPMQFGspcDShjY="
          "ynix:VPR2k/YSbrtzYc/BR6P8cMYNSLodqx+7juUY/V8EFDA="
        ];
      };
    };
  };

  # Off until this copy has a real token.
  systemd.services.spindle.unitConfig.ConditionPathExists = "${runDir}/executor-token";
}
