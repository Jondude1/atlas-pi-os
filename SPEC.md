# SPEC — Atlas Pi OS (placeholder name)

## 1. Idea

Omarchy-style: an opinionated, curated distro. One flash gives a complete,
working system with every default already chosen. There is no installer
wizard and no "now configure X" step. Updates = rebuild the image from
this repo and reflash / swap images; the running system is not hand-edited
into a unique snowflake.

AI-first means the OS is designed to be *operated by an AI*, not that a
chatbot is bolted onto a desktop. There is no desktop in v1, and no
voice/chat interface in v1 — the interface is a later module that will sit
on top of the operator's tool surface.

## 2. Architecture

```
  Breadboard / GPIO modules, services, network, storage   (the body)
                    |  structured JSON status + tool calls
               operatord  (on the Pi — hands + guardrails, NOT an LLM)
                    |  asks for intelligence when it needs it
        Brain chain (in priority order):
          1. Hermes on Athena          (primary; Atlas's brain of record)
          2. Nexus /atlas/ask-claude   (backup brain)
          3. Offline safe-mode rules   (Tier 0 rules below; no LLM needed)
```

### operatord is NOT an LLM

operatord is a small POSIX-shell daemon (BusyBox-compatible, no Python —
see §7). It never "thinks". It:

- publishes structured JSON health/status (services, network, rootfs
  write state, uptime — see `operatord status`),
- watches named services and heals them under Tier 0,
- exposes a module registry (curated, pre-approved units),
- writes a plain-English, JSON-lines action log: what broke, what it did,
  what the outcome was,
- enforces the guardrail tiers locally whether or not any brain is
  reachable. If Athena and Nexus are both down, Tier 0 still works.

## 3. Guardrail tiers (enforced in code, locally)

**Tier 0 — free to do alone, no approval, logged:**
restart a crashed service · clear temp · retry network · roll back a bad
config to the last backup.

**Tier 1 — do it, log it, must be reversible:**
enable a pre-approved module from the registry · apply a config change,
*with a backup taken before the change* (`operatord backup-config` /
`operatord apply-config` implement this).

**Tier 2 — always Jon's approval first, no exceptions:**
install new software not in the curated image · anything destructive ·
anything network-wide · anything involving money.

These mirror Jon's standing Atlas guardrails (money / send / delete
always confirm).

## 4. Storage design — the anti-2026-11-22 design

The previous card died from write wear + a power cut, ending in permanent
read-only mode with HA unable to write anything.

- **Read-only root filesystem.** The Buildroot rootfs is mounted `ro`.
  Nothing in normal operation writes to `/`.
- **RAM for the volatile stuff.** `/tmp`, `/run`, `/var/log`, and `/root`
  live on tmpfs (overlay `/etc/fstab`).
- **Writable config partition (built — see BUILDROOT.md).** SD partition
  3 (32M ext4, label `atlas-config`) mounted at `/config` holds only:
  hostname override, SSH authorised keys, Dropbear host keys, module
  enablement, config backups. Everything else can be reflashed without
  losing identity/config. *Build-stage decision (2026-12-02):* operatord's
  state dir lives directly on this partition
  (`/config/operatord-state`, wired in `S99operatord`) instead of a
  tmpfs-plus-sync scheme — simpler, and the writes are small, infrequent
  JSON-lines appends on a `noatime` mount, not per-action churn.
- **Power-pull tolerance is a release test**, not a hope: pull power 3×,
  it must boot clean every time (see WIP-STATE.md, remaining work).

## 5. Base system (v1)

- Buildroot (pinned, see BUILDROOT.md), BusyBox init — **not systemd**.
- Kernel: Raspberry Pi `bcm2711` defconfig (upstream raspberrypi4_64 base).
- Dropbear SSH (OpenSSH deliberately excluded — size).
- Ethernet with DHCP (`eth0`) in v1. Wi-Fi is v1.1 (firmware + config is
  the classic time-sink; it does not gate the operator proof).
- GPIO / I2C / SPI: `i2c-tools` + `libgpiod` tools in the image; kernel
  bcm2711 defconfig carries the BCM2835 I2C/SPI drivers. The header buses
  are enabled via `config.txt` dtparams (`dtparam=i2c_arm=on`,
  `dtparam=spi=on`) in our `board/atlas-pi-os/config_4.txt` — verified
  present in the built image's boot partition (RESULTS.md).
- Rootfs size in defconfig: 256M (upstream base was 120M).

## 6. Modules

Software modules mirror the breadboard hardware modules: curated units,
enabled/disabled in `/etc/operatord/modules.conf`, listed by
`operatord modules` and in `operatord status` JSON.

v1 registry: `base` (enabled) · `gpio-lab` · `mqtt` · `ha-bridge`
(all others disabled by default). Enabling a module is Tier 1.

Breadboard proof tools are stubbed in the overlay (`/usr/bin/gpio-blink`,
`/usr/bin/gpio-button`): they detect GPIO hardware, explain themselves
off-Pi, and define the on-Pi proof — LED on BCM17 blinks, button on BCM27
is read. Full sysfs/gpiod implementation is on-Pi work.

## 7. Implementation choice: POSIX shell, not Python

operatord is a single POSIX `sh` script + a demo service script.

- Fits a BusyBox rootfs with **zero added runtime**: Python 3 in a
  Buildroot image typically costs roughly 15–30 MB of rootfs (interpreter
  + stdlib) — a large fraction of a 256M image whose whole point is being
  small — plus slower cold start.
- Shell + BusyBox applets are already in the image by definition.
- Trade-off accepted: JSON is built with careful `printf` + escaping
  (values are ours, not arbitrary user input), and anything genuinely
  complex belongs in the brain (Hermes), not on the Pi.

## 8. v1 proof criteria

1. operatord self-heal proof passes on a dev machine (done — RESULTS.md).
2. Buildroot config loads (done — BUILDROOT.md). Full image compile:
   **done 2026-12-02** — verified `sdcard.img`, see RESULTS.md.
3. Image boots on the real Pi to a login; SSH in over Ethernet.
4. Power-pull ×3, still boots clean.
5. Kill a service on the Pi; operatord heals it and logs it in plain English.
6. Breadboard: `gpio-blink` blinks an LED; `gpio-button` reads a button.
