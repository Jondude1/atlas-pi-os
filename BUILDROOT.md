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

## Full image build — DONE (2026-12-02)

The full compile ran on this VM and produced a verified `sdcard.img`
(full evidence in RESULTS.md, "IMAGE" section). Reproduce with:

```
export PATH="$HOME/workspace/tooling/bin:$PATH"   # for bc + cpio, see below
cd .build/buildroot-2025.02.20
make BR2_EXTERNAL=/home/hatch/workspace/atlas-pi-os \
     O=/home/hatch/workspace/atlas-pi-os/.build/output \
     atlas_pi_os_defconfig
make BR2_EXTERNAL=/home/hatch/workspace/atlas-pi-os \
     O=/home/hatch/workspace/atlas-pi-os/.build/output -j2
# (or just run .build/run-build.sh, which does the make with the right PATH)
```

Output: `.build/output/images/sdcard.img` (320 MiB, sha256 in
RESULTS.md), staged at `.build/images-out/atlas-pi-os-v1-sdcard.img`.

Image-level work completed in this pass (was "still needs" before):

- **Read-only root:** our `board/atlas-pi-os/cmdline.txt` adds `ro`;
  overlay `/etc/inittab` remounts `/` **ro** (upstream remounts rw);
  overlay `/etc/fstab` puts `/tmp`, `/run`, `/var/log`, `/root` on tmpfs.
- **Writable config partition:** our `board/atlas-pi-os/genimage.cfg.in`
  + `post-image.sh` add SD partition 3 (32M ext4, label `atlas-config`),
  mounted at `/config`; `/etc/init.d/S05atlas-storage` seeds it on first
  boot (operatord config, hostname override, Dropbear host keys,
  `authorized_keys`). operatord state lives at
  `/config/operatord-state` (wired in overlay `S99operatord`).
- **I2C/SPI:** our `board/atlas-pi-os/config_4.txt` adds
  `dtparam=i2c_arm=on` and `dtparam=spi=on`.
- **First login, no baked credentials:** console root login (Buildroot
  default root, no password, local console only); Dropbear runs with
  `-s` (password logins disabled, key-only) and takes keys from
  `/config/authorized_keys`. Exact steps: README.md "First boot".

Build-host lessons from this run (this VM):

- **tar ownership:** extraction fails as root in this sandbox
  ("Cannot change ownership … Operation not permitted"). Buildroot
  unexports `TAR_OPTIONS`; the fix is `BR2_TAR_OPTIONS="--no-same-owner"`
  in the defconfig (now committed there).
- **bc / cpio:** Buildroot's dependency check needs both. apt installs
  on this VM are ephemeral (lost when the VM restarts), so they were
  built from GNU source into `~/workspace/tooling/bin` (persistent) and
  `run-build.sh` prepends that to PATH. bc's own build needs a manual
  `libmath.h` fix-up because `ed` is absent — done once, binary kept.
- **Runtime restarts kill the build** despite nohup/setsid (twice during
  this build). Buildroot/kernel makes resume incrementally on relaunch;
  no work was lost beyond the in-flight package.
- Parallelism was `-j2` (VM: 4 shared cores, ~8 GB RAM, little
  headroom). Total wall-clock was several hours including the two
  restart interruptions; the kernel (bcm2711 defconfig) and the two gcc
  stages dominate.
