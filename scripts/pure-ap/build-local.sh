#!/usr/bin/env bash
# Safe local build wrapper for XR1710G Pure L2 Bridge AP.
# Always cleans kernel + OOT wireless kmods when --clean-kernel is passed (default)
# to prevent struct net_device ABI drift, then runs all 10 offline anti-brick gates.
set -euo pipefail

JOBS="${JOBS:-$(nproc)}"
CLEAN_KERNEL="${CLEAN_KERNEL:-1}"

if [[ ! -f 1710-pure-ap.config ]]; then
  echo "Run this script from the repository root containing 1710-pure-ap.config" >&2
  exit 1
fi

echo "=== [1/5] Update & install feeds ==="
./scripts/feeds update -a
./scripts/feeds install -a
[[ -f scripts/fix-stale-golang-host.sh ]] && bash scripts/fix-stale-golang-host.sh
[[ -f scripts/select-feed-providers.sh ]] && FEED_PATCHES_STRICT=1 bash scripts/select-feed-providers.sh
[[ -f scripts/apply-feed-patches.sh ]] && FEED_PATCHES_STRICT=1 bash scripts/apply-feed-patches.sh

echo "=== [2/5] Apply 1710-pure-ap.config seed ==="
cp 1710-pure-ap.config .config
make defconfig

if [[ "$CLEAN_KERNEL" == "1" ]]; then
  echo "=== [3/5] Clean kernel + OOT kmods (enforce uniform net_device ABI) ==="
  make \
    target/linux/clean \
    package/base-files/clean \
    package/kernel/mac80211/clean \
    package/kernel/mt76/clean \
    package/kernel/gpio-button-hotplug/clean \
    package/network/config/airoha-an7581-mt7996-board/clean
else
  echo "=== [3/5] Skipping kernel clean (CLEAN_KERNEL=0) ==="
fi

echo "=== [4/5] Download & compile world (-j${JOBS}) ==="
make download -j"$JOBS"
make -j"$JOBS" world

echo "=== [5/5] Run 10-Gate Offline Anti-Brick Verification ==="
bash scripts/pure-ap/verify-gates.sh "$(pwd)"

echo "=== BUILD & GATES PASSED! Firmware artifacts: ==="
ls -lh bin/targets/airoha/an7581/*xr1710g*
