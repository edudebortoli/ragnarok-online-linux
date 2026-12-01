# Ragnarok Online LATAM on Linux

Run the **Ragnarok Online LATAM** Windows client on Linux with GE-Proton
(Wine + DXVK), entirely inside one folder — nothing installed system-wide.

The installer, the GameGuard workaround and the Steam stub live in
[victormlourenco/RO-Latam-Linux]; this repo is the **guide** for that setup
plus the pieces it doesn't ship: app-menu launchers for the game and for the
in-game `Setup.exe`, and every gotcha we hit getting it running.

**Tested:** Arch Linux + Hyprland + NVIDIA (GTX 1650 SUPER, driver 620.x),
GE-Proton 11-7 — patch client and game both confirmed running (Dec 2026).

## Requirements

- x86_64 Linux
- Vulkan-capable GPU with a working driver (NVIDIA proprietary, or Mesa
  RADV/ANV) — GE-Proton's Wine and DXVK both need Vulkan
- ~10 GB free disk (GE-Proton + ~4.8 GB client)
- `curl`, `tar`, `python3`, `git`
- optional: `zenity` (download progress dialogs), a terminal emulator for
  the launchers (`kitty` used below; others work)

## How it works

1. **GE-Proton** — GloriousEggroll's Wine build with DXVK and vkd3d
   bundled — is downloaded from GitHub, checked against the published
   `sha512sum`, and extracted next to the repo.
2. **GameGuard bypass** — GameGuard calls `WinVerifyTrust` on
   `C:\windows\system32\ntdll.dll`; under Wine that file is Wine's own
   *unsigned* reimplementation, so the check fails by construction. A small
   Python patch rewrites `wintrust.dll` to always report "trusted".
3. **Steam stub** — the client refuses to start without a Steam process, so
   a tiny `steam.exe` stand-in takes a global mutex and launches
   `Ragnarok.exe`.
4. **Client** — the official tarball is fetched from gnjoy LATAM's CDN,
   MD5-verified, and extracted into the prefix
   (`wine/drive_c/Gravity/Ragnarok`).

## Install

```sh
git clone https://github.com/victormlourenco/RO-Latam-Linux.git
cd RO-Latam-Linux
GE_PROTON_VERSION=GE-Proton11-7 ./install.sh
```

`install.sh` does everything: downloads GE-Proton, patches `wintrust.dll`,
creates the Wine prefix, downloads + verifies + extracts the client.
Rerunning it is safe — downloads resume, patches are idempotent.

Pick any GE-Proton release you like (`GE_PROTON_VERSION`); we tested
**GE-Proton11-7**. The scripts' built-in default is `GE-Proton11-6`.

## Play

```sh
GE_PROTON_VERSION=GE-Proton11-7 ./run.sh
```

> **The #1 gotcha:** `GE_PROTON_VERSION` must match the folder that was
> actually extracted — *every* time, install **and** run. If you see
> `GE-Proton wine not found at .../GE-Proton11-6-x86_64/...`, you installed
> a different build: pass the matching value, or `export
> GE_PROTON_VERSION=GE-Proton11-7` once in your shell.

## Desktop launchers

Terminal-only launching is fine, but a menu entry is nicer. This repo
installs two:

- **Ragnarok Online LATAM** — kitty → `run.sh` (the game)
- **Ragnarok Online LATAM Setup** — kitty → `Setup.exe` (the game's own
  patcher/settings window)

```sh
git clone https://github.com/edudebortoli/ragnarok-online-linux.git
cd ragnarok-online-linux
./launchers/install-launchers.sh /path/to/RO-Latam-Linux
```

The installer:

- auto-detects your GE-Proton build (no env var needed afterwards) and your
  terminal (`$TERMINAL`, kitty, foot, alacritty, ghostty, xterm),
- writes both `.desktop` files to `~/.local/share/applications/`, the setup
  runner to `~/.local/bin/ro-latam-setup`, and the icon (taken from the
  game repo) to the hicolor icon theme,
- sets permissions (`644` desktop files, `755` scripts) and refreshes the
  desktop/icon caches.

Works on any launcher that reads freedesktop entries: rofi, fuzzel, wofi,
GNOME, KDE.

### The quoting pitfall

Desktop entries are **not shell**: `Exec=` splits on whitespace and does no
expansion. An unquoted multi-word value like

```ini
Exec=kitty --title Ragnarok Online LATAM -e ./run.sh   # WRONG
```

leaves `Online` and `LATAM` as two extra arguments — kitty treats them as
the command to run and the entry silently does nothing (or hangs). Quote it:

```ini
Exec=kitty --title "Ragnarok Online LATAM" -e ./run.sh   # right
```

Also: `Exec` paths must be absolute — `~` is not expanded.

## Troubleshooting

| Symptom | Fix |
|---|---|
| `GE-Proton wine not found` | `GE_PROTON_VERSION` doesn't match the extracted folder — see the gotcha above |
| `game not found — run install.sh first` | client isn't extracted yet; run `install.sh` |
| Download keeps failing | just rerun `install.sh`; both downloads resume |
| GameGuard complains about `ntdll.dll` | rerun `install.sh` — it re-applies the `wintrust.dll` patch |
| Menu entry does nothing | check the `Exec` quoting (above) and that paths are absolute |
| Starting over | `rm -rf wine/` and rerun `install.sh` (wipes prefix + game + settings) |

## Credits

- [victormlourenco/RO-Latam-Linux](https://github.com/victormlourenco/RO-Latam-Linux)
  — the installer, `wintrust` patch, Steam stub and AppImage this guide is built on
- [GloriousEggroll/proton-ge-custom](https://github.com/GloriousEggroll/proton-ge-custom)
  — GE-Proton (Wine, DXVK, vkd3d)
- [alexandrephz/ragnarok-no-linux](https://gitlab.com/alexandrephz/ragnarok-no-linux)
  — the original GameGuard `WinVerifyTrust` workaround
