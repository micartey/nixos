{ ... }:

let
  # Nerd Font glyph from codepoint (private-use chars don't survive editors well)
  glyph = code: builtins.fromJSON ''"\u${code}"'';
in
{
  profiles = [ "default" ];

  # quick access
  catppuccin.rofi.enable = false;
  programs.rofi = {
    enable = true;
    theme = "custom";
    extraConfig = {
      # icons instead of mode names in the prompt
      display-drun = glyph "f135"; # nf-fa-rocket
      display-run = glyph "f120"; # nf-fa-terminal
      display-window = glyph "f2d2"; # nf-fa-window_restore
      # dmenu prompt set via `-p` in hyprland.nix (clipboard history)
    };
  };

  home.file = {
    theme = {
      source = ../dots/rofi/config.rasi;
      target = ".config/rofi/custom.rasi";
    };
  };
}
