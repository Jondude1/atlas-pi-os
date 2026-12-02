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

## Quick proof (any Linux box)

```sh
sh tests/run-proof.sh
```

Starts the demo service, kills it, runs operatord's watchdog, and verifies
the service was healed *and* a plain-English log entry was written.

## Status

Scaffold + operatord core + passing self-heal proof. The full Buildroot
image has **not** been compiled yet, and nothing has been flashed.
See `WIP-STATE.md`.
