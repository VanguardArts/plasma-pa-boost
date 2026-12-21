# plasma-pa-boost

Raise KDE Plasma's built-in **Audio Volume** ceiling from **150%** to **200%** —
and keep it there automatically across `plasma-pa` updates from `apt`.

## Screenshots

**Sound settings** — the Speakers slider now reaches 200%:

<img src="screenshots/sound-settings-200.png" alt="KDE Sound settings: Speakers slider at 200%" width="600">

**Volume OSD** — the volume keys and applet OSD can go up to 200%:

<img src="screenshots/osd-200.png" alt="KDE volume OSD showing 200%" width="600">

**Status** — `plasma-pa-boost status` confirms the patch is active:

<img src="screenshots/status.png" alt="plasma-pa-boost status output: PATCHED (ceiling 200%)" width="700">

## The problem

KDE Plasma's Audio Volume applet caps the volume slider at **150%** even with
*Raise maximum volume* enabled. That ceiling is hard-coded in `plasma-pa`:

- `src/qml/plugin.cpp` → `PulseAudio.MaximalVolume = normalVolume * 1.5` (applet + Sound settings sliders)
- `src/kded/audioshortcutsservice.cpp` → `raiseMaximumVolume() ? 150 : 100` (volume keys + OSD)

There is no configuration key for it.

## What this does

1. Downloads the `plasma-pa` source matching your installed package version.
2. Patches those constants from 150% → 200% (+6 dB).
3. Rebuilds the two affected plugins and installs them over the stock ones
   (originals are backed up).
4. Keeps the patch applied after every future `plasma-pa` update from `apt`
   (APT hook + systemd timer).

## Requirements

- KDE Plasma 6 (tested on Kubuntu / Ubuntu 26.04 with Plasma 6.6.5)
- `apt` and internet access (the source tarball is downloaded from download.kde.org)
- Build dependencies are installed automatically by the setup script

## Install

Requires `sudo` and internet access.

**Option A — from the release tarball (no git needed):**

```bash
curl -fL -o plasma-pa-boost.tar.gz \
  https://github.com/VanguardArts/plasma-pa-boost/archive/refs/tags/v1.0.0.tar.gz
tar xf plasma-pa-boost.tar.gz
cd plasma-pa-boost-1.0.0
sudo bash plasma-pa-boost-setup.sh
```

**Option B — git clone:**

```bash
git clone https://github.com/VanguardArts/plasma-pa-boost.git
cd plasma-pa-boost
sudo bash plasma-pa-boost-setup.sh
```

Or clone a specific release: `git clone --branch v1.0.0 --depth 1 https://github.com/VanguardArts/plasma-pa-boost.git`.

The setup script:

- installs the build dependencies,
- installs `/usr/local/sbin/plasma-pa-boost`,
- adds the APT hook `/etc/apt/apt.conf.d/99plasma-pa-boost`,
- enables the `plasma-pa-boost-check.timer` systemd timer,
- builds + installs the patched plugins for your installed plasma-pa,
- restarts `plasma-kded6` + `plasma-plasmashell` so 200% is available immediately.

Make sure **Raise maximum volume** is enabled in the Audio Volume applet settings.

## How the auto-repatch works

- **APT hook** — `DPkg::Post-Invoke` runs `plasma-pa-boost check` after every
  apt/dpkg transaction.
- **systemd timer** — `plasma-pa-boost-check.timer` re-checks 3 min after boot
  and every 6 h.
- `check` is a cheap no-op unless the installed `plasma-pa` version changed or
  the patched files were overwritten; then it re-downloads the matching upstream
  source, re-patches, rebuilds, reinstalls and reloads Plasma.
- If upstream changes its code so the patch no longer applies, it logs an error
  and leaves the stock binaries (150%) in place — nothing breaks.

## Commands

```bash
sudo plasma-pa-boost status    # show patch state
sudo plasma-pa-boost apply     # force (re)apply
sudo plasma-pa-boost check     # apply only if needed
sudo plasma-pa-boost revert    # restore stock plasma-pa, disable hook + timer
```

Log: `/var/log/plasma-pa-boost.log`
State: `/var/lib/plasma-pa-boost/state`
Stock backups: `/var/lib/plasma-pa-boost/orig/<pkg-version>/`

## Uninstall

```bash
sudo plasma-pa-boost revert
sudo rm -f /usr/local/sbin/plasma-pa-boost /etc/apt/apt.conf.d/99plasma-pa-boost \
    /etc/systemd/system/plasma-pa-boost-check.service /etc/systemd/system/plasma-pa-boost-check.timer
sudo systemctl daemon-reload
sudo rm -rf /var/lib/plasma-pa-boost /var/log/plasma-pa-boost.log
```

## Notes & caveats

- 200% = +6 dB digital gain. KDE's own warning ("Prolonged use of this feature
  will damage the device's speakers...") still applies.
- After a `plasma-pa` package update the ceiling briefly returns to 150% until
  the hook's rebuild finishes (usually under a minute).
- Tested against `plasma-pa` 6.6.5 on Ubuntu 26.04 (Plasma 6.6). Other versions
  should work as long as the patched code lines are present; otherwise the
  script fails safe and logs.

## Related

- [Volume Booster](https://github.com/VanguardArts/volume-booster) — a standalone
  Linux system-tray app for boosting quiet audio above 100% (no KDE patch needed).

## Vanguard Arts

- **Website:** https://vanguardarts.vip/
- **Support:** [https://vanguardarts.vip/contact](https://vanguardarts.vip/contact)

## License

MIT — see [LICENSE](LICENSE).
