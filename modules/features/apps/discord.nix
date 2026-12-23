{
  self,
  inputs,
  ...
}:
{
  flake.nixosModules.apps.imports = [ self.nixosModules.discord ];

  flake.nixosModules.discord = { ... }: {
    preferences.autostart = [ "discord" ];

    nixpkgs.config.allowUnfreePackages = [
      "discord-phoenix"
    ];

    home-manager.sharedModules = [ self.homeModules.discord ];
  };

  flake.homeModules.discord =
    { config, ... }:
    let
      theme = config.theme.active;
    in
    {

      imports = [ inputs.nixcord.homeModules.nixcord ];

      stylix.targets.nixcord.enable = false;

      programs.nixcord = {
        enable = true;

        discord.phoenix = {
          enable = true;
          clientMod = "sunbird";

        };

        # discord.vencord.enable = true;
        # discord.openASAR.enable = false;

        # discord.commandLineArgs = [
        #  "--enable-features=WebRTCPipeWireCapturer"
        # ];

        # vesktop.enable = true;
        # config = {
        #   useQuickCss = true;
        #   frameless = true;
        #   themeLinks = [
        #     theme.discord-theme-url
        #   ];
        # };
      };
    };

  # TODO: add concord - the TUI for Discord
}
