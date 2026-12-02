# Atlas Pi OS *(placeholder name — Jon has not named this distro yet)*

A small, from-scratch Linux distro for a Raspberry Pi 4B, built with
**Buildroot**. Omarchy-style in spirit: opinionated, curated, one flash =
a working system, zero setup decisions, and updates happen by rebuilding
the image from this repo — not by mutating a running system.

**AI-first, with the operator as the core.** There is no voice or chat UI
in v1 (that comes later, as a module). The centre of the system is
`operatord`: a tiny, dependency-light local daemon that exposes the
machine to an AI brain in a structured way and enforces guardrails
locally, in code.

Canonical repo: **github.com/Jondude1/atlas-pi-os** (public — never commit
secrets; see `.gitignore`).

## Target hardware

Jon's old Home Assistant Raspberry Pi 4B. The board is healthy (verified
from photos, 2026-12-01); what died on 2026-11-22 was its microSD card
(permanent read-only failure). Home Assistant now lives on Nexus, so the
Pi is free for this. A new spare SD card will be used — and the distro is
designed read-only-first so a card does not get eaten again.

## Layout

| Path | What |
|---|---|
| `SPEC.md` | Architecture, brain chain, guardrail tiers, storage design |
| `WIP-STATE.md` | What is done / verified / remaining, with evidence |
| `RESULTS.md` | Actual test output (self-heal proof) |
| `BUILDROOT.md` | Pinned Buildroot version, config status, full-build needs |
| `operatord/` | The operator daemon (POSIX shell, BusyBox-friendly) + demo service |
| `configs/` | Buildroot defconfig (BR2_EXTERNAL tree) |
| `board/atlas-pi-os/rootfs-overlay/` | Files installed into the image: operatord, init script, gpio tool stubs |
| `tests/` | Runnable proof scripts (no Pi needed) |

## First boot (read this before flashing)

The image deliberately contains **no baked-in password or SSH key** —
this repo is public. The SD card has 3 partitions: `boot`, the
**read-only** rootfs, and a small writable **config** partition mounted
at `/config`. That config partition is the only persistent writable
storage; `/tmp`, `/run`, `/var/log` and `/root` are RAM (tmpfs).

1. **Console login (first boot).** Attach HDMI + keyboard (or serial,
   ttyAMA0 115200). Log in as `root` — the Buildroot default root
   account has **no password**, and this works *only on the local
   console*. SSH password logins are disabled in the image
   (Dropbear runs with `-s`), so this empty password is **not**
   reachable over the network.
2. **Give root a password (optional but recommended).** On the console:
   `mount -o remount,rw /` → `passwd` → `mount -o remount,ro /`.
   The change persists on the rootfs partition itself.
3. **Set up SSH (key-only).** Put your public key in a file named
   `authorized_keys` on the **config partition**. Easiest ways:
   - before first boot: mount partition 3 of the flashed card on any
     Linux box and copy the file to its root, or
   - on the Pi console: `cp /path/to/authorized_keys /config/authorized_keys`
     (e.g. from a USB stick).
   On every boot, `S05atlas-storage` installs `/config/authorized_keys`
   as root's SSH keys and restores the Dropbear host keys stored in
   `/config/dropbear/` (generated on first boot, then stable).
   Then: `ssh root@<pi-ip>` — keys only, no password prompt will work.
4. **Optional config on the same partition:** `/config/hostname`
   (one line, overrides the hostname), `/config/operatord/modules.conf`
   and `services.conf` (seeded from the image defaults on first boot;
   your edits win), operatord state + config backups live under
   `/config/operatord-state/`.

## Quick proof (any Linux box)

```sh
sh tests/run-proof.sh
```

Starts the demo service, kills it, runs operatord's watchdog, and verifies
the service was healed *and* a plain-English log entry was written.

## Status

**v1 image built and verified (2026-12-02) — ready to flash.**
`sdcard.img` (320 MiB, sha256 in RESULTS.md) with boot / read-only
rootfs / writable config partitions; rootfs contents, partition layout,
and boot files all inspected and recorded in RESULTS.md. Nothing has
been flashed yet — flashing needs Jon's spare SD in a reader on a
reachable machine. See `WIP-STATE.md`.
