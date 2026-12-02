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
