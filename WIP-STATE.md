# WIP-STATE — Atlas Pi OS (placeholder name)

Last updated: 2026-12-02, image build pass. **The v1 image is built and
verified — it is ready to flash.** Nothing has been flashed yet.

## Done

- [x] Project scaffold in `~/workspace/atlas-pi-os`, git-initialised.
      Canonical remote: **github.com/Jondude1/atlas-pi-os** (public, created
      by Jon 2026-12-01 20:58 ET).
- [x] README.md + SPEC.md: architecture, brain chain, guardrail tiers,
      read-only-root / RAM-logs / writable-config-partition design.
- [x] operatord core (POSIX shell, BusyBox-friendly, no Python):
      JSON status, service watchdog (Tier 0 restart), JSON-lines
      plain-English action log, module registry, Tier 1
      backup-before-change (`backup-config` / `apply-config`),
      simulated demo service for the self-heal proof.
- [x] Rootfs overlay: operatord + demo service installed to `/usr`,
      BusyBox/SysV init script `S99operatord` (not systemd), default
      services/modules configs, `gpio-blink` / `gpio-button` stubs.
- [x] Buildroot BR2_EXTERNAL tree + defconfig based on upstream
      `raspberrypi4_64` (Dropbear, i2c-tools, libgpiod, overlay, 256M rootfs).
- [x] `.gitignore` covering `.build/`, images, and secret patterns
      (repo is public).
- [x] **Image wiring:** read-only root (`ro` cmdline, inittab
      `remount,ro`, tmpfs fstab for `/tmp` `/run` `/var/log` `/root`),
      writable config partition (genimage partition 3, ext4 label
      `atlas-config`, mounted at `/config`, seeded by
      `S05atlas-storage`), `config.txt` dtparams for I2C/SPI,
      key-only Dropbear (`-s`) + console first-login story documented
      in README.md — no credential baked into the repo or image.
- [x] **Full Buildroot image build** on this VM (Buildroot 2025.02.20,
      `make -j2`), including the `BR2_TAR_OPTIONS` sandbox fix and
      source-built `bc`/`cpio` host tools. See BUILDROOT.md.

## Verified (with evidence)

- [x] **Self-heal proof passes on this VM** — `tests/run-proof.sh`:
      originally demo pid 22267 → healed as 22339; re-run after the
      image wiring on 2026-12-02: pid 79935 → healed as 80002,
      `"outcome":"healed"` log entry, Tier 1 backup created,
      `ALL CHECKS PASSED`, exit 0. Verbatim output: RESULTS.md.
- [x] **Buildroot config loads** — Buildroot **2025.02.20** (pinned LTS),
      `make … atlas_pi_os_defconfig` exit 0. Evidence: BUILDROOT.md.
- [x] All shell scripts pass `sh -n` / `bash -n` syntax checks.
- [x] **Image verified** (RESULTS.md, "IMAGE" section):
      `sdcard.img` 335544832 bytes, sha256
      `c715249f1d7e3ef63200a01cc1d8eae11dc70d3a095dc123466236bc685f8e7d`;
      fdisk shows p1 32M FAT boot / p2 256M rootfs / p3 32M config;
      config partition label `atlas-config`; boot partition contains
      kernel `Image`, Pi 4 DTB, `config.txt` with I2C/SPI dtparams and
      `cmdline.txt` with `ro`; rootfs (debugfs) contains
      `/usr/sbin/operatord`, `S05atlas-storage` + `S99operatord`
      (both 100755), Dropbear, gpio tools, and the read-only/tmpfs
      fstab. Flash-ready copy staged at
      `.build/images-out/atlas-pi-os-v1-sdcard.img` (+ `.sha256`).
- [x] Pushes to Jondude1/atlas-pi-os verified via API — see "Push" below.

## Push

Pushed via the GitHub Git Data API (plain `git push` has no credentials
in this shell, per the known VM pattern). History:

- Scaffold pass: scaffold commit `336f645c33476eb84fae8629b66e22ad20096b1c`,
  followed by a WIP commit (`498f2c3…` per that pass's report; local git
  log shows the equivalent local commits `d80d5ca` / `9738d55` — API
  pushes create new commit SHAs, so local and remote SHAs differ while
  trees match).
- Image pass: commit `638f3d854029ac6bf43c2a305feec290bcfc01bf` on
  `main`, pushed via the Git Data API on top of the previous remote
  HEAD `498f2c3adfeb8a518bfdfd97c7e2912001e83516`, with correct file
  modes (init/tool scripts 100755 — this also repaired the scaffold
  push's flattened modes). Remote tree verified via API after pushing:
  **31 files**, matching the local tree, **no `.build/` paths, no
  image files, no secret-pattern files** (`bad_paths: []`).
  (This WIP note itself was added in a follow-up commit on top.)

## Remaining

- [ ] **Flash Jon's spare SD — JON STEP:** Jon needs to put the spare SD
      card in a reader attached to a machine Helios can reach, then the
      staged image (`.build/images-out/atlas-pi-os-v1-sdcard.img`) can
      be written to it. Nothing can be flashed until then, and nothing
      was flashed in this pass.
- [ ] Boot test on the real Pi 4B (login + SSH over Ethernet, using the
      README "First boot" steps).
- [ ] Power-pull test ×3 on the real Pi (must boot clean each time).
- [ ] On-Pi self-heal proof (kill a real service, operatord heals + logs).
- [ ] Breadboard proof: implement `gpio-blink` / `gpio-button` on-Pi
      (currently stubs), LED on BCM17, button on BCM27.
- [ ] Wi-Fi (v1.1), MQTT / ha-bridge modules, voice/chat interface
      (later module, explicitly out of v1 scope).
- [ ] Distro name — Jon has not named it; "Atlas Pi OS" is a placeholder
      everywhere it appears.
