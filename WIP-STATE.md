# WIP-STATE — Atlas Pi OS (placeholder name)

Last updated: 2026-12-01 (ET) / 2026-12-02 (UTC), v1 scaffold pass.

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

## Verified (with evidence)

- [x] **Self-heal proof passes on this VM** — `tests/run-proof.sh`:
      demo pid 22267 killed → watchdog restarted it as pid 22339 →
      plain-English JSON-lines entry with `"outcome":"healed"` →
      Tier 1 backup created → `ALL CHECKS PASSED`, exit 0.
      Verbatim output: RESULTS.md.
- [x] **Buildroot config loads** — Buildroot **2025.02.20** (pinned LTS),
      `make … atlas_pi_os_defconfig` exit 0, `.config` (127K) contains
      Dropbear / i2c-tools / libgpiod / rootfs overlay. Evidence: BUILDROOT.md.
- [x] All shell scripts pass `sh -n` syntax check.
- [x] Push to Jondude1/atlas-pi-os verified via API — see "Push" below.

## Push

Pushed via the GitHub Git Data API (plain `git push` has no credentials in
this shell, per the known VM pattern; the API push used the remote's HEAD
as its base). Verified via API after pushing:

- Scaffold commit: `336f645c33476eb84fae8629b66e22ad20096b1c` on `main`
- Remote tree listing confirmed: **22 files**, matching the local tree,
  **no `.build/` paths and no secret-pattern files** (`bad_paths: []`)
- This WIP update was pushed as a follow-up commit on top; its SHA is the
  current `main` HEAD in github.com/Jondude1/atlas-pi-os.

## Remaining

- [ ] **Full Buildroot image build** (multi-hour compile; not started).
      Includes: read-only-root wiring (boot cmdline `ro`, tmpfs fstab),
      writable config partition in the genimage layout, `config.txt`
      dtparams for I2C/SPI, first-login credential story (Jon's call;
      never bake credentials into this public repo). See BUILDROOT.md.
- [ ] **Flash Jon's spare SD — JON STEP:** Jon needs to put the spare SD
      card in a reader attached to a machine Helios can reach. Nothing
      can be flashed until then, and nothing was flashed in this pass.
- [ ] Boot test on the real Pi 4B (login + SSH over Ethernet).
- [ ] Power-pull test ×3 on the real Pi (must boot clean each time).
- [ ] On-Pi self-heal proof (kill a real service, operatord heals + logs).
- [ ] Breadboard proof: implement `gpio-blink` / `gpio-button` on-Pi
      (currently stubs), LED on BCM17, button on BCM27.
- [ ] Wi-Fi (v1.1), MQTT / ha-bridge modules, voice/chat interface
      (later module, explicitly out of v1 scope).
- [ ] Distro name — Jon has not named it; "Atlas Pi OS" is a placeholder
      everywhere it appears.
