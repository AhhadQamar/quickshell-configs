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
    liveReload = lib.mkEnableOption "editing the QML in place (no rebuild on save)";
    liveReloadPath = lib.mkOption {
      type = lib.types.str;
      default = "${config.home.homeDirectory}/src/quickshell-config/config";
      description = "Working copy of the config folder used when liveReload is on.";
    };
  };

  config = lib.mkIf cfg.enable {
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

    home.activation.prepareQuickshellLiveReload = lib.mkIf cfg.liveReload (lib.hm.dag.entryBefore ["checkLinkTargets"] ''
      d="$HOME/.config/quickshell"
      if [ -d "$d" ] && [ ! -L "$d" ]; then
        find "$d" -maxdepth 1 -type l -delete
        rmdir "$d" 2>/dev/null || true
      fi
    '');

    home.activation.linkWalColorsQml = lib.hm.dag.entryAfter ["linkGeneration"] ''
      mkdir -p "$HOME/.cache/wal"
      if [ ! -s "$HOME/.cache/wal/colors.qml" ]; then
        ${pkgs.coreutils}/bin/install -m 644 \
          ${./WalColors.fallback.qml} "$HOME/.cache/wal/colors.qml"
      fi
      ln -sfn "$HOME/.cache/wal/colors.qml" "$HOME/.config/quickshell/WalColors.qml"
    '';
  };
}
