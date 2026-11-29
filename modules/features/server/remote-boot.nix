# Boot safety for servers nobody can walk up to: a new generation (new kernel,
# broken network config) that can't come back up falls back to the last one
# that did, without anyone choosing it in the boot menu.
#
# - systemd-boot boot counting: a new entry gets `tries` boots. It only counts
#   as good once boot-complete.target is reached; an entry that runs out of
#   tries is skipped in favour of the previous good generation.
# - boot-health gates boot-complete.target: the node must be back on the
#   tailnet (= reachable for us) within 10 minutes, or it reboots and burns a
#   try. It only runs while an entry is still on probation (systemd only pulls
#   boot-complete.target in then), so a good generation never reboot-loops.
# - Every failure must END IN A REBOOT for the counter to move: panic=10 turns
#   panics into reboots, boot.panic_on_fail makes a failing initrd panic
#   instead of waiting in emergency mode, and the IPMI watchdog (host configs)
#   resets a hung system.
{...}: {
  flake.nixosModules.remote-boot = {
    config,
    lib,
    pkgs,
    ...
  }: {
    boot.loader.systemd-boot.bootCounting = {
      enable = true;
      tries = 3;
    };

    boot.kernelParams = ["panic=10" "oops=panic" "boot.panic_on_fail"];

    systemd.services.boot-health = {
      description = "Gate boot-complete.target on being back on the tailnet";
      requiredBy = ["boot-complete.target"];
      before = ["boot-complete.target"];
      after = ["network-online.target" "tailscaled.service"];
      wants = ["network-online.target"];
      path = [config.services.tailscale.package pkgs.jq];
      script = ''
        for _ in $(seq 1 60); do
          state=$(tailscale status --peers=false --json 2>/dev/null | jq -r .BackendState || true)
          if [ "$state" = Running ]; then
            echo "tailnet up: this generation is good"
            exit 0
          fi
          sleep 10
        done
        echo "not on the tailnet after 10 minutes: rebooting to burn a boot try"
        exit 1
      '';
      serviceConfig = {
        Type = "oneshot";
        RemainAfterExit = true;
        TimeoutStartSec = "15min";
        FailureAction = "reboot";
      };
    };
  };
}
