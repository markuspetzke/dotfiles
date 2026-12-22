# bin

Own scripts called by Hyprland, systemd, Steam or Thunar, and used by hand. They are versioned
here and linked into `~/.local/bin` (which is in `PATH`); `theme-setup` creates the links:

```sh
for f in ~/.config/bin/*; do [ "${f##*.}" = md ] || ln -sf "$f" ~/.local/bin/; done
```

| Script | Purpose |
| --- | --- |
| `theme-setup` | setup on a new machine (laptop): scripts, bash config, commit check, font, session services, theme; reports missing programs and sudo steps (`--check`: check only) |
| `theme` | switch the desktop theme (`theme`, `theme <name>`), see `themes/README.md` |
| `menu` | start menu (Super key, start button in the bar): the theme's own `startmenu.py` (winxp), hyprlauncher otherwise; stays in the background, every call shows or hides it. If the theme's menu cannot start (e.g. `python-gobject` is missing), hyprlauncher opens instead and a notification says why |
| `idle-test` | test the idle chain (laptop: dimming, then screensaver, lock, DPMS) with short timeouts; shortens the profile's hypridle config and the shared `hypridle-common.conf` |
| `launcher-hide` | hide programs listed in `hypr/launcher-hidden.txt` from the launcher (they stay installed) |
| `theme-greeter` | adapt the login screen (sysc-greet) to the theme |
| `theme-browser` | build the browser theme (Helium) from `themes/<name>/browser.json` |
| `theme-fastfetch-logo` | build the fastfetch logo of the active theme: `private/logo.png` as pixel art, `fastfetch-logo.txt` otherwise (called by `theme`) |
| `video-tags` | mark windows with playing video so they are not dimmed (only for themes with dimming; runs on window and player events, `media-watch.service`) |
| `theme-wallpaper` | theme wallpaper by time of day or in rotation (timer every 10 min); `--next`/`--prev` skip in rotating themes (`Super+Shift+N/M`) |
| `theme-sound` | play a theme sound (dunst, `theme-lock`) |
| `theme-lock` | lock with theme sounds (hypridle `lock_cmd`) |
| `screensaver` | start/stop the theme screensaver (hypridle); pauses once the monitors are off |
| `stream-deaths` | death counter for OBS (`Super+X`, `Super+Shift+X`, `Super+Ctrl+X`) |
| `stream-clip` | save the OBS replay buffer (`Super+C`) |
| `obs-ws` | minimal obs-websocket v5 client (Python stdlib) |
| `dotfiles-check` | check the repo: Lua, shell (with shellcheck if installed), Python, JSON, systemd units, all themes (Waybar and Thunar CSS loads in GTK, every color used is defined, `palette.lua` has the colors Hyprland needs), the running Hyprland config; runs before every commit (`.githooks/pre-commit`) |
| `cpu-stability` | stability test for CPU undervolting (Curve Optimizer): every core alone, then all cores, with result verification; reports hardware errors (MCE) and a previous run that ended in a freeze or reboot (`cpu-stability [min per core] [min all cores] [rounds]`, needs `stress-ng`) |
| `bt` | Bluetooth on the laptop (starts powered off): `bt toggle`, `bt open` (on + bluetui), `bt idle-off` (off after 10 min without a device, via `bt-idle-off.timer`); used by the Waybar module |
| `backup-check` | check backups and restart overdue ones (daily via `backup-check.timer`); `backup-check status` shows when each backup last succeeded. Also reads the NAS health (SMART, reallocated/pending sectors, last mirror run) when the NAS is on; `backup-check nas` does only that |
| `backup-documents` | the weekly backup chain: `backup-documents storaged` copies `~/Documents` and `~/Pictures` to `/mnt/storageD` (`backup-storaged.timer`, Sun 11:00), plus the own scripts in `~/.local/bin` that are not in this repo; `backup-documents nas` then copies storageD to the NAS (rsync daemon, SMB otherwise; wakes the NAS during the day). Never deletes, overwritten files go to `.versionen/<date>/`. `--dry-run` shows what would happen |
| `backup-hetzner` | NAS -> Hetzner Storage Box, encrypted with restic (`backup-hetzner.timer`, Sun 13:00): back up, tidy old snapshots, verify a sample once a month. `backup-hetzner check` verifies 5 %, any other argument goes to restic (`backup-hetzner snapshots`) |
| `stream-setup-backup` | copy the OBS/PipeWire setup to `~/Documents/Twitch/setup` (before `backup-storaged`) |
| `sonycam` | Sony α7 III as a webcam: gphoto2 -> ffmpeg -> v4l2loopback (`/dev/video10` "SonyCam"); reconnects by itself and reloads the OBS source |
| `obs-spiel` | Steam launch option `obs-spiel %command%`: game sound to the OBS sink `obs_spiel`, picture through obs-vkcapture; `obs-spiel-audio` is its watcher that moves streams of games that pick the default output themselves |
| `bild-drehen` | rotate images (`bild-drehen left\|right FILE...`; the Thunar actions pass `links`/`rechts`): JPG lossless, AVIF/PNG re-encoded, RAW through the Orientation tag |
| `router-backup` | weekly OpenWrt config archive (`sysupgrade -b`) from the router to `/mnt/storageD/Documents/Backups/Router` (`router-backup.timer`, Sun 10:30; keeps 8), from there on to the NAS and Hetzner. Uses `~/.ssh/router-backup`, which the router only allows to produce the archive (forced command in `authorized_keys`) |
| `ublock-policy` | builds the Chromium policy that locks Helium's uBlock Origin to `browser/ublock-filters.txt` (filters, lists and trusted sites rewritten at every start, dashboard locked); install with `ublock-policy \| sudo install -Dm644 /dev/stdin /etc/chromium/policies/managed/ublock.json`, `--check` compares with the installed file. See `browser/README.md` |
| `gaming-gate` | gaming only after the gym (desktop profile only): `gaming-gate.service` quits Steam, the Modrinth App and games while there is no `gym-YYYY-MM-DD` file for today (day ends 04:00); Wednesday, Saturday and Sunday are free (`GAMING_GATE_FREE_DAYS`). The phone (Tasker) creates the file after a gym visit and Syncthing brings it over (`GAMING_GATE_DIR`, default a hidden folder in the Obsidian vault). `gaming-gate status`/`check` show the state |
| `phone` | talk to the phone. Through KDE Connect (paired, same network): `phone status`, `phone ring`, `phone url <link>`, `phone clip [text]` (default: PC clipboard); `phone waybar` feeds the Waybar module and redraws on every KDE Connect change. Through scrcpy (USB): `phone mirror` (window; also middle click on the module), `phone cam [front]` (webcam on the second v4l2loopback device `PhoneCam`, `/dev/video11`; run again to stop) |

The backups need local files that are not in git, in `~/.config/backup/`: `restic-hetzner.pass`
(without it the Hetzner backup is unreadable), `rsync-nas.pass` and `nas.env` with
`NAS_MAC=aa:bb:cc:dd:ee:ff` for Wake-on-LAN (`NAS_IP=...` if the NAS is not at 192.168.1.100).
The units only run on the desktop (`ConditionHost`).
