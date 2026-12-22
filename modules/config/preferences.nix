{
  flake.nixosModules.system =
    { config, lib, ... }:
    let
      inherit (lib) mkOption types;
      # A program to run: a package runs its main program (lib.getExe), a
      # string is a shell command.
      program = types.either types.str types.package;
    in
    {
      options.preferences = {
        username = mkOption {
          type = types.str;
          default = "vyke";
          description = "Primary user account name";
        };
        configDirectory = mkOption {
          type = types.str;
          default = "/home/${config.preferences.username}/Projects/urosevicvuk/ynix";
          defaultText = lib.literalExpression ''"/home/''${config.preferences.username}/Projects/urosevicvuk/ynix"'';
          description = "Path to the NixOS configuration flake";
        };
        terminal = mkOption {
          type = types.str;
          default = "kitty";
          description = ''
            Default terminal emulator: the command that starts it. It must
            accept `-e <command>` (kitty, ghostty, alacritty and wezterm do).
          '';
        };
        theme = mkOption {
          type = types.str;
          default = "gruvbox";
          description = "Active color theme (name of theme in modules/config/themes/)";
        };
        timeZone = mkOption {
          type = types.str;
          default = "Europe/Belgrade";
          description = "System timezone";
        };
        autostart = mkOption {
          type = types.listOf program;
          default = [ ];
          example = lib.literalExpression ''[ pkgs.bitwarden-desktop "kitty -e tmux a" ]'';
          description = ''
            Programs started with the graphical session. A package runs its
            main program; a string is a shell command.

            Feature modules add their own entry next to where they install the
            program; the compositor module turns the list into its startup
            config.
          '';
        };
        keymap = mkOption {
          type = types.lazyAttrsOf (
            types.oneOf [
              types.str
              types.package
              types.attrs
            ]
          );
          default = { };
          example = lib.literalExpression ''
            {
              "Mod+Alt+Y" = "kitty -e yazi";        # shell command
              "Mod+Alt+Z" = pkgs.firefox;           # runs its main program
              "Mod+Ctrl+P" = { action.spawn = [ "playerctl" "play-pause" ]; allow-when-locked = true; };
            }
          '';
          description = ''
            Global keybinds, keyed by niri key syntax ("Mod+Alt+Y"). A string
            is a shell command, a package runs its main program, an attrset is
            passed through as a raw niri bind.

            Feature modules bind their own launchers. Two modules binding the
            same key to different commands or packages is an evaluation error
            (raw attrset binds are merged instead, so keep those in one place).
          '';
        };
      };
    };
}
