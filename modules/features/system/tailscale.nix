{self, ...}: {
  flake.nixosModules.system.imports = [self.nixosModules.tailscale];

  flake.nixosModules.tailscale = {
    config,
    pkgs,
    ...
  }: {
    # Tray icon; only started where a compositor reads preferences.autostart.
    preferences.autostart = ["${pkgs.tailscale-systray}/bin/tailscale-systray"];

    services.tailscale = {
      enable = true;
      openFirewall = true;
      extraUpFlags = ["--operator=${config.preferences.username}"];
    };
    networking = {
      firewall = {
        trustedInterfaces = ["tailscale0"];
        checkReversePath = "loose";
      };
      hosts = {
        "100.114.242.127" = ["anorlondo"];
        "100.98.108.115" = ["ariandel"];
        "100.65.95.49" = ["estus"];
        "100.69.65.49" = ["firelink1"];
        "100.67.30.125" = ["firelink2"];
        "100.113.11.55" = ["firelink3"];
      };
    };
  };
}
