# BUILDROOT — pinned version, config status, what's left

## Pinned version

**Buildroot 2025.02.20** (2025.02 LTS branch, latest point release listed
on buildroot.org at fetch time).

- Tarball: `https://buildroot.org/downloads/buildroot-2025.02.20.tar.gz` (8.6 MB)
- Fetched + extracted to `.build/buildroot-2025.02.20/` — `.build/` is
  gitignored and must never be committed (this repo is public).
- Build output dir used: `.build/output/`

## Our config

This repo is a **BR2_EXTERNAL tree** (`external.desc`, `external.mk`,
`Config.in`). Defconfig: `configs/atlas_pi_os_defconfig`, based on upstream
`raspberrypi4_64_defconfig` with these changes layered on (marked `[ATLAS]`
in the file):

- `BR2_SYSTEM_HOSTNAME="atlaspi"` (placeholder name)
- `BR2_PACKAGE_DROPBEAR=y` — SSH, small
- `BR2_PACKAGE_I2C_TOOLS=y`, `BR2_PACKAGE_LIBGPIOD=y` + tools — GPIO/I2C/SPI
- `BR2_ROOTFS_OVERLAY="$(BR2_EXTERNAL_ATLAS_PI_OS_PATH)/board/atlas-pi-os/rootfs-overlay"`
  — installs operatord, demo service, `S99operatord` BusyBox/SysV init
  script (not systemd), gpio-blink/gpio-button stubs, default configs
- Rootfs size 120M → 256M

## Config step — VERIFIED

Command run (2026-12-02, this VM):

```
cd .build/buildroot-2025.02.20
make BR2_EXTERNAL=/home/hatch/workspace/atlas-pi-os \
     O=/home/hatch/workspace/atlas-pi-os/.build/output \
     atlas_pi_os_defconfig
```

Result: exit 0, "configuration written to …/.build/output/.config"
(127K). Verified present in the generated `.config`:

```
BR2_PACKAGE_DROPBEAR=y
BR2_PACKAGE_I2C_TOOLS=y
BR2_PACKAGE_LIBGPIOD=y
BR2_ROOTFS_OVERLAY="$(BR2_EXTERNAL_ATLAS_PI_OS_PATH)/board/atlas-pi-os/rootfs-overlay"
```

## NOT done: full image build

The full compile was deliberately **not** launched in this pass (it is a
multi-hour cross-compile: toolchain + kernel + rootfs).

What the full build still needs, in order:

1. Host build prerequisites for Buildroot on the build machine
   (the config step's host tools already built fine here; a full build may
   surface more — e.g. additional host packages — resolve as they appear).
2. `make BR2_EXTERNAL=… O=…` (no target = world) in the Buildroot tree.
3. During/after that build, the remaining image-level work:
   - rootfs read-only wiring: `root=/… ro` in the Pi boot cmdline /
     genimage layout, tmpfs mounts for `/tmp`, `/var/log`, `/run`
     (fstab in the overlay), and the separate writable config partition
     in the genimage config (the upstream raspberrypi genimage layout has
     boot + rootfs only — config partition is new work).
   - `config.txt` dtparams to enable I2C/SPI on the header.
   - A root password / SSH key story for first login (Tier 2 territory:
     Jon's call, do not bake any credential into a public repo — the image
     must take the key from the config partition at flash time).
4. Flash the resulting `sdcard.img` to Jon's spare SD (Jon step — see
   WIP-STATE.md) and run the on-Pi proofs from SPEC §8.
