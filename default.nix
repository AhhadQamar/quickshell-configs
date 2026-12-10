{
  config,
  pkgs,
  lib,
  ...
}: let
  cfg = config.programs.licht-quickshell;
  musicPython = pkgs.python3.withPackages (p: [p.ytmusicapi]);
  qsMusicPy = pkgs.writeShellScriptBin "qs-music-py" ''
    exec ${musicPython}/bin/python3 "$@"
  '';
in {
  options.programs.licht-quickshell = {
    enable = lib.mkEnableOption "my Quickshell config";

    liveReload = lib.mkEnableOption ''
      editing the QML in place: ~/.config/quickshell links to a working copy
      of this repo's config folder and Quickshell reloads on every save, with
      no rebuild. Needs one rebuild to switch on or off, and requires
      liveReloadPath to be set
    '';

    liveReloadPath = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
      example = "/home/alice/projects/quickshell-configs/config";
      description = ''
        Absolute path to a working copy of this repo's `config` folder.
        Only used (and required) when liveReload is enabled.
      '';
    };
  };

  config = lib.mkIf cfg.enable {
    assertions = [
      {
        assertion = !cfg.liveReload || cfg.liveReloadPath != null;
        message = "programs.licht-quickshell.liveReload needs programs.licht-quickshell.liveReloadPath to be set.";
      }
    ];

    home.packages = with pkgs; [
      quickshell
      imagemagick
      sound-theme-freedesktop
      grim
      qsMusicPy
      deno
    ];

    xdg.configFile."quickshell" =
      if cfg.liveReload
      then {source = config.lib.file.mkOutOfStoreSymlink cfg.liveReloadPath;}
      else {
        source = ./config;
        recursive = true;
      };

    # The normal setup makes ~/.config/quickshell a real folder of links;
    # going live needs it to be one link instead. Clear the old links first
    # (only links: anything else in there is left alone).
    home.activation.prepareQuickshellLiveReload = lib.mkIf cfg.liveReload (lib.hm.dag.entryBefore ["checkLinkTargets"] ''
      d="$HOME/.config/quickshell"
      if [ -d "$d" ] && [ ! -L "$d" ]; then
        find "$d" -maxdepth 1 -type l -delete
        rmdir "$d" 2>/dev/null || true
      fi
    '');

    # After linkGeneration, not just writeBoundary: before it, the mkdir would
    # make ~/.config/quickshell a real folder and, with liveReload on,
    # home-manager could not replace it with its link.
    home.activation.linkMatugenColorsQml = lib.hm.dag.entryAfter ["linkGeneration"] ''
      mkdir -p "$HOME/.cache/matugen"
      # Seed with real QML, not an empty file: Quickshell fails to load an
      # empty MatugenColors.qml before the first `matugen image`.
      if [ ! -s "$HOME/.cache/matugen/MatugenColors.qml" ]; then
        ${pkgs.coreutils}/bin/install -m 644 \
          ${./MatugenColors.fallback.qml} "$HOME/.cache/matugen/MatugenColors.qml"
      fi
      ln -sfn "$HOME/.cache/matugen/MatugenColors.qml" "$HOME/.config/quickshell/MatugenColors.qml"
    '';
  };
}
