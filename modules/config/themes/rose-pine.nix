{
  # Rosé Pine (main variant) — palette from base16-schemes rose-pine.yaml
  flake.theme.rose-pine = {
    base00 = "#191724"; # base
    base01 = "#1f1d2e"; # surface
    base02 = "#26233a"; # overlay
    base03 = "#6e6a86"; # muted
    base04 = "#908caa"; # subtle
    base05 = "#e0def4"; # text
    base06 = "#e0def4"; # text
    base07 = "#524f67"; # highlight high
    base08 = "#eb6f92"; # love
    base09 = "#f6c177"; # gold
    base0A = "#ebbcba"; # rose
    base0B = "#31748f"; # pine
    base0C = "#9ccfd8"; # foam
    base0D = "#c4a7e7"; # iris
    base0E = "#f6c177"; # gold
    base0F = "#524f67"; # highlight high

    rounding = 12;
    gaps-in = 4;
    gaps-out = 8;
    active-opacity = 1;
    inactive-opacity = 1;
    blur = false;
    border-size = 2;
    animation-speed = "fast";

    fetch = "none";

    # btop ships no rose-pine theme; use the one stylix generates from the base16 palette
    btop-theme = "stylix";
    discord-theme-url = "https://raw.githubusercontent.com/rose-pine/discord/main/dist/rose-pine.css";
    nvim-theme = "rose-pine";
    nvim-theme-style = "main";
    nvim-lualine-theme = "rose-pine";
    tmux-powerkit-theme = "rose-pine";
    tmux-powerkit-variant = "main";
    opencode-theme = "rosepine";
    spicetify-color-scheme = "RosePine";
    dms-theme = {
      dir = "rose-pine";
      id = "rosePine";
      variant = "rosePine"; # main; also "moon", "dawn"
    };
    stylix-polarity = "dark";
    stylix-wallpaper-url = "https://raw.githubusercontent.com/rose-pine/wallpapers/main/illustration/leafy.png";
    stylix-wallpaper-hash = "sha256-/abJuAweceUFRRxe+V/uP00shgYrDOAS/vSzSS5OoDU=";
  };
}
