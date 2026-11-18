{
  lib,
  pkgs,
  ...
}:
{
  # patches on top of "${inputs.hektor-nix}/home/modules" that only apply
  # to this host — not upstreamed since they're either host-specific
  # (keyboard layout) or in-progress (openrouter option isn't wired up yet)

  options.ai-tools.opencode = {
    openrouter.enable = lib.mkEnableOption "openrouter provider for opencode";
  };

  config = {
    home.file.".config/niri/config.kdl".source = lib.mkForce ./niri-config.kdl;

    # upstream hektor-nix aliases every font category to Iosevka Term SS08,
    # which makes document/browser text render as thin white-looking glyphs.
    # Keep Iosevka for monospace (terminals) but restore normal UI fonts.
    stylix.fonts = {
      sansSerif = lib.mkForce {
        package = pkgs.dejavu_fonts;
        name = "DejaVu Sans";
      };
      serif = lib.mkForce {
        package = pkgs.dejavu_fonts;
        name = "DejaVu Serif";
      };
      emoji = lib.mkForce {
        package = pkgs.noto-fonts-color-emoji;
        name = "Noto Color Emoji";
      };
    };

    dconf.settings = {
      "org/gnome/settings-daemon/plugins/media-keys" = {
        custom-keybindings = lib.mkForce [
          "/org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/custom0/"
          "/org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/custom1/"
          "/org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/custom2/"
        ];
      };

      "org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/custom2" = {
        binding = "<Super><Shift>m";
        command = "kitty --class=whisper-float -o remember_window_size=no -o initial_window_width=800 -o initial_window_height=300 whisper-realtime";
        name = "Whisper Voice to Text";
      };
    };
  };
}
