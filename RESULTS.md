# RESULTS — test evidence

## Self-heal proof — `sh tests/run-proof.sh`

Run on this x86 VM (no Pi), 2026-12-02 ~01:59 UTC. Exit code 0.
**ALL CHECKS PASSED.** Verbatim output:

```
== 1. start demo service ==
demo-service started (pid 22267)
demo pid: 22267
demo service is running
== 2. status (JSON) before kill ==
{
  "ts": "2026-12-02T01:59:19Z",
  "hostname": "htch-runtime",
  "uptime_seconds": 15378,
  "rootfs": "writable",
  "network": [{"name":"host0","state":"up"}],
  "services": [{"name":"demo","description":"Demo service","running":true,"pid":"22267"}],
  "modules": [{"name":"base","enabled":true,"description":"Core system: networking, SSH, operatord"},{"name":"gpio-lab","enabled":false,"description":"Breadboard GPIO/I2C/SPI tools (blink, button)"},{"name":"mqtt","enabled":false,"description":"MQTT client for Home Assistant on Nexus"},{"name":"ha-bridge","enabled":false,"description":"Home Assistant bridge (talks to HA on Nexus, never a local HA)"}]
}
== 3. kill the demo service (simulated crash) ==
demo service is dead (as expected)
== 4. run operatord watchdog (Tier 0 self-heal) ==
Demo service was not running, so operatord restarted it. It is running again (pid 22339).
watchdog: checked=1 healed=1
== 5. verify healed ==
new demo pid: 22339
PASS: service healed (old pid 22267 -> new pid 22339)
== 6. verify plain-English log entry ==
{"ts":"2026-12-02T01:59:21Z","event":"service_restarted","tier":0,"service":"demo","message":"Demo service was not running, so operatord restarted it. It is running again (pid 22339).","outcome":"healed"}
PASS: plain-English JSON-lines log entry present
== 7. Tier 1 config backup check ==
operatord backed up /tmp/tmp.YapvZlQH0X/app.conf to /tmp/tmp.YapvZlQH0X/state/backups/app.conf.20261202-015921.bak before any change, so the change can be undone.
/tmp/tmp.YapvZlQH0X/state/backups/app.conf.20261202-015921.bak
PASS: config backup created before change
ALL CHECKS PASSED
```

Note: `rootfs: writable` is correct *for the VM* — the read-only root is a
property of the built Pi image, not of operatord running on a dev box.
operatord reports the state; it does not claim it.

## Buildroot config step

See BUILDROOT.md — defconfig loaded, `.config` written (127K), and
Dropbear / I2C tools / libgpiod / rootfs overlay all confirmed present in
the generated `.config`. Full image compile was **not** run in this pass.

## Self-heal proof — re-run after image wiring (2026-12-02)

`sh tests/run-proof.sh` re-run after the operatord init-script changes
(the daemon itself is unchanged; the overlay `S99operatord` gained the
/config state-dir wiring). Exit 0, **ALL CHECKS PASSED** again:
demo pid 79935 killed → watchdog restarted it as pid 80002 →
`"outcome":"healed"` log entry → Tier 1 backup created.

## IMAGE — full Buildroot build (2026-12-02, this VM)

Full `make -j2` build of Buildroot 2025.02.20 with
`atlas_pi_os_defconfig` completed; genimage wrote the SD image.
Build notes (all in BUILDROOT.md): `BR2_TAR_OPTIONS="--no-same-owner"`
was required in this sandbox; `bc`/`cpio` were built from source into
`~/workspace/tooling` after apt installs were lost to a VM restart;
the build itself was killed by two runtime restarts and resumed
incrementally both times.

**Image:** `.build/output/images/sdcard.img`, staged ready to flash at
`.build/images-out/atlas-pi-os-v1-sdcard.img` (`.build/` is gitignored;
the image is NOT in git/GitHub).

```
size:   335544832 bytes (320 MiB)
sha256: c715249f1d7e3ef63200a01cc1d8eae11dc70d3a095dc123466236bc685f8e7d
```

**Partition layout** (`fdisk -l sdcard.img`, Buildroot host fdisk):

```
sdcard.img1 *   32M   c  W95 FAT32 (LBA)   boot
sdcard.img2    256M  83  Linux            rootfs
sdcard.img3     32M  83  Linux            config
```

**Config partition:** `config.ext4` — `blkid` reports
`LABEL="atlas-config" TYPE="ext4"`, dumpe2fs state clean.

**Boot partition** (mtools listing of `boot.vfat`): `Image` (kernel),
`bcm2711-rpi-4-b.dtb` (+400/cm4/cm4s), `start4.elf`, `fixup4.dat`,
`overlays/`, `config.txt`, `cmdline.txt`. The generated
`rpi-firmware/config.txt` ends with the [ATLAS] lines
`dtparam=i2c_arm=on` / `dtparam=spi=on`; `cmdline.txt` is
`root=/dev/mmcblk0p2 rootwait ro console=tty1 console=ttyAMA0,115200`.

**Rootfs contents** (debugfs listing of `rootfs.ext4`) — all present,
all scripts mode 100755:

- `/usr/sbin/operatord` (7027 bytes), `/usr/sbin/dropbear`
- `/etc/init.d/S05atlas-storage`, `/etc/init.d/S50dropbear`,
  `/etc/init.d/S99operatord`
- `/usr/bin/gpio-blink`, `/usr/bin/gpio-button`, libgpiod tools
  (`gpioinfo`, `gpioget`, `gpioset`, …), `/usr/lib/operatord/demo-service`
- `/etc/fstab` (dumped and read): root `ext4 ro,noauto`; tmpfs for
  `/tmp`, `/run`, `/var/log`, `/root`; `/dev/mmcblk0p3 /config ext4
  rw,noatime,nosuid,nodev`
- `/etc/inittab` contains `::sysinit:/bin/mount -o remount,ro /`
- `/etc/default/dropbear` contains `DROPBEAR_ARGS="-s"` (SSH key-only)

Not yet proven (needs the real Pi): boot, SSH login, power-pull ×3,
on-Pi self-heal, breadboard LED/button. See WIP-STATE.md.
