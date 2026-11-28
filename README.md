# quickshell-configs

My [Quickshell](https://quickshell.org) desktop shell (bar, launcher, panels, lock screen and more), written in QML and packaged as a **flake** that exposes a **Home Manager module**.

It lives in its own repo so the shell can be developed and versioned separately from my [NixOS config](https://github.com/AhhadQamar/nixos), which consumes it as a flake input.

> This is a personal config. It is tuned to my setup (Hyprland, Pywal, one laptop), so expect to adjust things rather than use it as a drop-in product.

## What's in it

| Area               | Files (in `config/`)                                                                                                                          |
| ------------------ | --------------------------------------------------------------------------------------------------------------------------------------------- |
| Bar and workspaces | `Bar.qml`, `Workspaces.qml`, `WorkspacePill.qml`, `Tray.qml`, `Island.qml`, clocks and status chips                                           |
| Launcher           | `Launcher.qml`, `Fuzzy.qml`, `Calc.qml`, `PackageSearch.qml` (Nix package search, helpers in `nixsearch/`)                                    |
| Clipboard          | `ClipboardManager.qml`, `ClipPanel.qml`, `ClipStore.qml`, thumbnails in `clip/`                                                               |
| Notifications      | `NotificationServer.qml`, `NotificationPopups.qml`, `NotificationPanel.qml`                                                                   |
| Music player       | `MusicPlayer.qml`, `Music.qml`, `MusicLists.qml`, helper scripts in `music/` (search, lyrics, covers, downloads)                              |
| Downloads          | `Downloads.qml`, `DownloadPanel.qml`, `Aria2.qml`, helpers in `downloads/`                                                                    |
| System updater     | `SystemUpdater.qml`, `Updater.qml`, helper scripts in `sysupd/` (check, build, apply, rollback)                                               |
| Lock screen        | `Lock.qml`, `LockStage.qml`, `LockModel.qml`                                                                                                  |
| Other panels       | wallpaper switcher, night light, screen time, screenshot tools, power menu, Bluetooth and network popups, volume/brightness OSD, polkit agent |
| Theming            | `Style.qml`, `Colors.qml`, `Icons.qml`, with `WalColors.qml` generated from Pywal                                                             |

The login screen (greetd + cage + Quickshell) in the NixOS repo also reuses several of these files (`Style.qml`, `Colors.qml`, `LockModel.qml` and others), so keep them self-contained.

## Requirements

- **Nix** with flakes enabled and **Home Manager** (the module is a Home Manager module).
- A **Hyprland** session: workspaces and window tracking use Hyprland.
- **Pywal**: colours come from `~/.cache/wal/colors.qml`. The module seeds a fallback palette (`WalColors.fallback.qml`) so the shell still starts before the first `wal -i`.
- The module installs `quickshell`, `imagemagick`, `grim`, `deno`, `sound-theme-freedesktop` and a Python with `ytmusicapi` for the music player.
- Some features expect other tools and services from the host config, for example `aria2` (downloads), `cava` (visualizer), `yt-dlp` (music downloads), `nh` (system updater), and a PAM service named `qs-lock` (lock screen). See my NixOS repo for how these are provided.

## Install

Add the flake as an input and import the module.

```nix
# flake.nix
{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.05";
    home-manager.url = "github:nix-community/home-manager/release-26.05";
    quickshell-config = {
      url = "github:AhhadQamar/quickshell-configs";
      inputs.nixpkgs.follows = "nixpkgs"; # only used for the dev shell
    };
  };

  outputs = {nixpkgs, home-manager, quickshell-config, ...}: {
    nixosConfigurations.myhost = nixpkgs.lib.nixosSystem {
      modules = [
        home-manager.nixosModules.home-manager
        {
          home-manager.users.alice = {
            imports = [quickshell-config.homeManagerModules.default];
            programs.licht-quickshell.enable = true;
          };
        }
      ];
    };
  };
}
```

Rebuild, then start Quickshell from your compositor (for example `exec-once = quickshell` in Hyprland). The config is linked to `~/.config/quickshell`.

## Options

| Option                                     | Type           | Default | Description                                                                                                                                                      |
| ------------------------------------------ | -------------- | ------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `programs.licht-quickshell.enable`         | bool           | `false` | Install the shell and link its config                                                                                                                            |
| `programs.licht-quickshell.liveReload`     | bool           | `false` | Link `~/.config/quickshell` to a working copy so QML edits reload instantly, with no rebuild                                                                     |
| `programs.licht-quickshell.liveReloadPath` | null or string | `null`  | Absolute path to your working copy of this repo's `config/` folder. **Required** when `liveReload` is on (the build fails with a clear message if it is missing) |

## Developing

Clone the repo anywhere you like and enable live reload, pointing at your clone:

```nix
programs.licht-quickshell = {
  enable = true;
  liveReload = true;
  liveReloadPath = "/home/alice/projects/quickshell-configs/config";
};
```

Rebuild once to switch it on. After that, saving a `.qml` file reloads Quickshell immediately. `WalColors.qml` is created inside the `config/` folder by the module and is git-ignored.

Other things you can do in the repo:

```bash
nix develop          # or use direnv: dev shell with quickshell, alejandra, statix, deadnix
nix fmt              # format the Nix files
```

To test unpushed Nix changes against a consumer config, without committing:

```bash
sudo nixos-rebuild switch --flake ~/nixos#myhost \
  --override-input quickshell-config path:$HOME/projects/quickshell-configs
```

Use `path:` rather than `git+file:` so uncommitted edits are included.

## Updating a consumer

After pushing here, in the config that uses it:

```bash
nix flake update quickshell-config
```

## Repository layout

```text
flake.nix                  exposes homeManagerModules.default, formatter, dev shell
default.nix                the Home Manager module (options, packages, links)
WalColors.fallback.qml     palette used until Pywal has generated one
config/                    the Quickshell config (shell.qml is the entry point)
  *.qml                    bar, panels, lock screen, components
  music/ downloads/ sysupd/ nixsearch/ clip/    helper scripts for each feature
```

## History

This repo was split out of my NixOS config with `git filter-repo`, so the full history of the shell is preserved.

## Licence

No licence file is present yet. Until one is added, all rights are reserved.
