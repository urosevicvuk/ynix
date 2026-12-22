{self, ...}: {
  flake.nixosModules.desktop.imports = [self.nixosModules.audio];

  flake.nixosModules.audio = {
    config,
    pkgs,
    ...
  }: {
    environment.systemPackages = with pkgs; [
      wiremix
      headsetcontrol
      # JACK apps: run them as `pw-jack <app>` (replaces the deprecated
      # services.pipewire.jack.enable, which set a global LD_LIBRARY_PATH).
      pipewire.jack
    ];

    services.pulseaudio.enable = false;

    services.pipewire = {
      enable = true;
      alsa.enable = true;
      alsa.support32Bit = true;
      pulse.enable = true;
      wireplumber.enable = true;
    };

    preferences.keymap."Mod+Alt+V" = "${config.preferences.terminal} -e wiremix";
  };
}
