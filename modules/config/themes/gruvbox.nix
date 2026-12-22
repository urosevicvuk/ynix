{
  flake.theme.gruvbox = {
    base00 = "#282828";
    base01 = "#3c3836";
    base02 = "#504945";
    base03 = "#665c54";
    base04 = "#bdae93";
    base05 = "#d5c4a1";
    base06 = "#ebdbb2";
    base07 = "#fbf1c7";
    base08 = "#fb4934";
    base09 = "#fe8019";
    base0A = "#fabd2f";
    base0B = "#b8bb26";
    base0C = "#8ec07c";
    base0D = "#83a598";
    base0E = "#d3869b";
    base0F = "#d65d0e";

    rounding = 12;
    gaps-in = 4;
    gaps-out = 8;
    active-opacity = 1;
    inactive-opacity = 1;
    blur = false;
    border-size = 2;
    animation-speed = "fast";

    fetch = "none";

    btop-theme = "gruvbox_dark_v2";
    discord-theme-url = "https://raw.githubusercontent.com/shvedes/discord-gruvbox/refs/heads/main/gruvbox-dark.theme.css";
    nvim-theme = "gruvbox";
    nvim-theme-style = "dark";
    nvim-lualine-theme = "gruvbox_dark";
    tmux-powerkit-theme = "gruvbox";
    tmux-powerkit-variant = "dark";
    opencode-theme = "gruvbox";
    # A [section] of the spicetify Text theme's color.ini
    spicetify-color-scheme = "Gruvbox";
    # DankMaterialShell registry theme: `dir` under dms-plugin-registry/themes,
    # `id` from its theme.json, `variant` as DMS stores it in registryThemeVariants
    dms-theme = {
      dir = "gruvbox-multi";
      id = "gruvboxMulti";
      variant.dark = {
        accent = "blue";
        flavor = "classic-medium-dark";
      };
    };
    stylix-polarity = "dark";
    stylix-wallpaper-url = "https://gruvbox-wallpapers.pages.dev/wallpapers/mix/wall.jpg";
    stylix-wallpaper-hash = "sha256-AyRt1FpaQR1hp9ERP+MRk4M58I0mzVsE7x9TtnBCSiw=";
  };
}
