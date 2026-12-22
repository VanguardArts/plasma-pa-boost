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

- KDE Plasma 6 — tested on Kubuntu / Ubuntu 26.04 with Plasma 6.6.5
- An **`apt`-based** distro (Kubuntu, Ubuntu, Debian, …) — the setup script
  uses `apt` and the auto-repatch uses the APT hook
- Internet access (build dependencies come from `apt`; the matching `plasma-pa`
  source is downloaded from download.kde.org)
- `sudo`

## Install

**One-time install. Takes ~2–3 minutes. Needs `sudo`, `apt` and internet access.**

**Option A — release tarball (no git needed).** Copy-paste this block into a
terminal:

```bash
curl -fL -o plasma-pa-boost.tar.gz \
  https://github.com/VanguardArts/plasma-pa-boost/archive/refs/tags/v1.0.0.tar.gz
tar xf plasma-pa-boost.tar.gz
cd plasma-pa-boost-1.0.0
sudo bash plasma-pa-boost-setup.sh
```

You'll be asked for your `sudo` password. The setup script then does everything
else by itself:

1. installs the build dependencies with `apt`,
2. installs `/usr/local/sbin/plasma-pa-boost`, the APT hook
   (`/etc/apt/apt.conf.d/99plasma-pa-boost`) and enables the
   `plasma-pa-boost-check.timer` systemd timer,
3. downloads the `plasma-pa` source matching your installed package version,
   patches the ceiling from 150% → 200%, rebuilds and installs the two plugins
   (the stock originals are backed up),
4. restarts `plasma-kded6` + `plasmashell` so 200% is available right away
   (your panel/tray blinks once).

It ends by printing the status — you should see `status: PATCHED (ceiling 200%)`.

**Then turn it on:** open the **Audio Volume** applet (or System Settings →
Sound) and make sure **Raise maximum volume** is enabled. The slider now goes
up to 200%.

**Check at any time:**

```bash
sudo plasma-pa-boost status    # → status: PATCHED (ceiling 200%)
```

**Option B — git clone (instead of the curl block):**

```bash
git clone https://github.com/VanguardArts/plasma-pa-boost.git
cd plasma-pa-boost
sudo bash plasma-pa-boost-setup.sh
```

Prefer a pinned release with git?
`git clone --branch v1.0.0 --depth 1 https://github.com/VanguardArts/plasma-pa-boost.git`

## After install: hands-off and automatic

Once the setup script finishes, **you don't need to do anything again**. Normal
`plasma-pa` updates from `apt` are re-patched for you:

- **APT hook** — `/etc/apt/apt.conf.d/99plasma-pa-boost` runs
  `plasma-pa-boost check` at the end of every apt/dpkg transaction (as root).
- **systemd timer** — `plasma-pa-boost-check.timer` (enabled) runs the same
  check 3 min after boot and every 6 h as a backstop. It is a fast no-op while
  the patch is in place.

If the installed `plasma-pa` version changed or the patched plugins were
overwritten, `check` downloads the matching upstream source, re-patches,
rebuilds, reinstalls and restarts `plasma-kded6` + `plasmashell` — all
unattended.

What you'll notice when `apt` updates `plasma-pa`:

- the `apt` command sits on its last line for a minute or two while the hook
  rebuilds (expected — it happens at the end of the same `apt` run),
- the panel/tray blinks once as Plasma reloads,
- the ceiling is back at 200% when it returns.
- If the update ran without a graphical session (e.g. an unattended upgrade at
  boot), the patch is still built and installed and takes effect at your next
  login.
- No internet when the hook ran (e.g. offline upgrade)? The patch isn't lost —
  the next check (next apt run or the 6 h timer) retries automatically.

**The one fail-safe case:** if a future `plasma-pa` changes its source code so
the patch no longer applies (or the rebuild fails), the tool leaves the stock
150% plugins in place — nothing breaks — and logs the reason to
`/var/log/plasma-pa-boost.log`. It keeps retrying on every check; a temporary
problem fixes itself, but an upstream code change needs a newer release of
`plasma-pa-boost`. Until then `sudo plasma-pa-boost status` reports
`NOT patched (ceiling 150%)`.

## Commands

```bash
sudo plasma-pa-boost status    # show patch state
sudo plasma-pa-boost apply     # force (re)apply the patch now
sudo plasma-pa-boost check     # apply only if needed (what the hook + timer run)
sudo plasma-pa-boost revert    # restore stock plasma-pa, disable hook + timer
```

Log: `/var/log/plasma-pa-boost.log`
State: `/var/lib/plasma-pa-boost/state`
Stock backups: `/var/lib/plasma-pa-boost/orig/<pkg-version>/`

## Uninstall

Uninstalling takes two steps: undo the patch, then remove the tool's files.

**Step 1 — restore stock Plasma (back to 150%) and disarm the auto-repatch:**

```bash
sudo plasma-pa-boost revert
```

This puts the original `plasma-pa` plugins back, stops and disables the systemd
timer, disables the APT hook and reloads Plasma (the panel/tray blinks once).
After this you're on stock Plasma again. *(If `revert` ever reports no backup
found, `sudo apt-get install --reinstall plasma-pa` restores the stock files.)*

**Step 2 — remove the tool's files (copy-paste as one block):**

```bash
sudo rm -f /usr/local/sbin/plasma-pa-boost \
    /etc/apt/apt.conf.d/99plasma-pa-boost \
    /etc/apt/apt.conf.d/99plasma-pa-boost.disabled \
    /etc/systemd/system/plasma-pa-boost-check.service \
    /etc/systemd/system/plasma-pa-boost-check.timer
sudo systemctl daemon-reload
sudo rm -rf /var/lib/plasma-pa-boost /var/log/plasma-pa-boost.log
```

That's it — nothing of `plasma-pa-boost` is left. The build dependencies
installed during setup (cmake, Qt6/KF6 dev packages, …) are ordinary apt
packages and are left alone; remove them with `apt` if you don't want them.

## Notes & caveats

- 200% = +6 dB digital gain. KDE's own warning ("Prolonged use of this feature
  will damage the device's speakers...") still applies.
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
