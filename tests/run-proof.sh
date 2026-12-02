#!/bin/sh
# Self-heal proof: runs anywhere (x86 VM included), no Pi needed.
# 1. start demo service  2. kill it  3. run operatord watchdog
# 4. verify service is alive again AND a plain-English log entry exists.
set -u
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
WORK=$(mktemp -d)
export OPERATORD_CONFIG_DIR="$WORK/etc/operatord"
export OPERATORD_STATE_DIR="$WORK/state"
export OPERATORD_RUN_DIR="$WORK/run"
export OPERATORD_LOG_FILE="$WORK/state/action.log.jsonl"
export DEMO_PID_FILE="$WORK/run/demo.pid"
export DEMO_HEARTBEAT_FILE="$WORK/run/demo.heartbeat"
mkdir -p "$OPERATORD_CONFIG_DIR" "$OPERATORD_STATE_DIR" "$OPERATORD_RUN_DIR"

# Config for this run: point the registry at the real demo-service script.
printf 'demo|%s|%s|Demo service\n' "$DEMO_PID_FILE" "$ROOT/operatord/demo-service" > "$OPERATORD_CONFIG_DIR/services.conf"
cp "$ROOT/operatord/modules.conf.example" "$OPERATORD_CONFIG_DIR/modules.conf"

echo "== 1. start demo service =="
"$ROOT/operatord/demo-service"
PID1=$(cat "$DEMO_PID_FILE"); echo "demo pid: $PID1"
kill -0 "$PID1" && echo "demo service is running"

echo "== 2. status (JSON) before kill =="
"$ROOT/operatord/operatord" status

echo "== 3. kill the demo service (simulated crash) =="
kill -9 "$PID1"; sleep 1
if kill -0 "$PID1" 2>/dev/null; then echo "FAIL: demo still alive after kill"; exit 1; else echo "demo service is dead (as expected)"; fi

echo "== 4. run operatord watchdog (Tier 0 self-heal) =="
"$ROOT/operatord/operatord" watchdog

echo "== 5. verify healed =="
PID2=$(cat "$DEMO_PID_FILE"); echo "new demo pid: $PID2"
kill -0 "$PID2" || { echo "FAIL: demo not running after watchdog"; exit 1; }
[ "$PID2" != "$PID1" ] || { echo "FAIL: pid did not change"; exit 1; }
echo "PASS: service healed (old pid $PID1 -> new pid $PID2)"

echo "== 6. verify plain-English log entry =="
cat "$OPERATORD_LOG_FILE"
grep -q 'was not running, so operatord restarted it. It is running again' "$OPERATORD_LOG_FILE" \
  || { echo "FAIL: plain-English heal entry missing from log"; exit 1; }
grep -q '"outcome":"healed"' "$OPERATORD_LOG_FILE" || { echo "FAIL: healed outcome missing"; exit 1; }
echo "PASS: plain-English JSON-lines log entry present"

echo "== 7. Tier 1 config backup check =="
printf 'setting=old\n' > "$WORK/app.conf"
"$ROOT/operatord/operatord" backup-config "$WORK/app.conf"
ls "$OPERATORD_STATE_DIR/backups/" | grep -q 'app.conf.*\.bak' || { echo "FAIL: backup not created"; exit 1; }
echo "PASS: config backup created before change"

# Cleanup the healed demo instance.
kill "$PID2" 2>/dev/null || true
echo "ALL CHECKS PASSED"
echo "workdir was: $WORK"
