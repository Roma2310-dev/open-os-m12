#!/usr/bin/env bash
# Cloud build trial: unmodified LineageOS 21 for Galaxy M12 (m12).
# Usage: build.sh sync | build
set -Eeuo pipefail

# Surface the exact failing command as a public annotation: job logs
# need admin rights, annotations do not.
on_err() {
  rc=$?
  echo "::error::build.sh failed (exit $rc) at line $1: $2"
  if [ -f "${GITHUB_WORKSPACE:-$PWD}/build.log" ]; then
    # Extract the actual error lines, not the raw tail: run 8's tail
    # was flooded by a huge target-cacert-apex-* module list and the
    # real "error:" line never reached the annotation. Long lines are
    # truncated in the middle so both ends stay visible.
    python3 - "${GITHUB_WORKSPACE:-$PWD}/build.log" <<'PYEOF' || true
import re, sys
try:
    lines = open(sys.argv[1], errors="replace").read().splitlines()
except OSError:
    lines = []
hits = [l.strip() for l in lines if re.search(r"(^|\s)error:|FAILED:|fatal errors", l)]
# Dedupe by cause: run 9 emitted 14+ identical-cause lines
# (undefined module "cts_defaults"), flooding the annotation and
# hiding any distinct error behind them. Show one example per
# cause with its count instead.
def cause(l):
    m = re.search(r'undefined module "([^"]+)"', l)
    if m: return "undefined:" + m.group(1)
    m = re.search(r'unrecognized module type "([^"]+)"', l)
    if m: return "type:" + m.group(1)
    return re.sub(r"^error: [^:]+:\d+:\d+: ", "error: ", l)[:120]
groups = {}
for l in hits:
    groups.setdefault(cause(l), []).append(l)
out = []
for c, ls in list(groups.items())[:15]:
    l = ls[0]
    if len(l) > 400:
        l = l[:250] + " ...[truncated]... " + l[-120:]
    if len(ls) > 1:
        l += f" (x{len(ls)})"
    out.append(l)
if not out:
    out = [l.strip()[:400] for l in lines[-10:]]
msg = "build.log errors: " + " | ".join(out)
print("::error::" + msg[:3500].replace("%", "%25").replace("\r", "%0D").replace("\n", "%0A"))
PYEOF
  fi
  df -h / /mnt 2>/dev/null | tail -n +2 | python3 -c \
    'import sys; print("::error::disk at failure: " + sys.stdin.read().replace("%","%25").replace("\r","%0D").replace("\n","%0A"))' || true
}
trap 'on_err $LINENO "$BASH_COMMAND"' ERR

LINEAGE_BRANCH="${LINEAGE_BRANCH:-lineage-21.0}"
DEVICE="${DEVICE:-m12}"
WORKSPACE="${GITHUB_WORKSPACE:-$PWD}"
SRC_DIR="$WORKSPACE/lineage"

report_disk() {
  echo "== disk =="
  df -h "$WORKSPACE" / /mnt 2>/dev/null || df -h
  free -h || true
}

free_runner_disk() {
  # Run 4 filled the runner disk during sync (No space left on device).
  # The workflow swapfile eats up to 12G of the same disk: disk space
  # is the binding constraint, not RAM, so drop it. Then remove the
  # large preinstalled toolchains this build never uses.
  sudo swapoff /mnt/swapfile 2>/dev/null || true
  sudo rm -f /mnt/swapfile || true
  sudo rm -rf /opt/hostedtoolcache /opt/az /usr/local/.ghcup \
    /home/runner/.rustup /home/runner/.cargo \
    /usr/lib/google-cloud-sdk /usr/local/share/chromium \
    /opt/google /usr/share/gradle* /usr/local/gradle* \
    /usr/local/lib/android /usr/share/dotnet /opt/ghc \
    /usr/local/share/boost /opt/microsoft /usr/share/swift \
    /usr/local/share/powershell /usr/local/share/miniconda \
    /usr/local/lib/node_modules || true
  sudo docker image prune --all --force >/dev/null 2>&1 || true
  sudo apt-get clean || true
}

sync_sources() {
  set -x
  free_runner_disk
  report_disk
  echo "== preflight =="
  uname -a
  python3 --version
  git --version
  git lfs version || true
  command -v repo
  repo --version
  ls -la "$WORKSPACE" "$WORKSPACE/manifests"
  # Identity and LFS must exist before repo init, regardless of the
  # workflow step that was supposed to set them.
  git config --global user.name "open-os-m12 CI"
  git config --global user.email "ci@localhost"
  git lfs install --skip-repo || true
  mkdir -p "$SRC_DIR"
  cd "$SRC_DIR"
  if [ ! -d .repo ]; then
    if ! repo init -u https://github.com/LineageOS/android.git \
        -b "$LINEAGE_BRANCH" --depth=1 --git-lfs --no-clone-bundle \
        > "$WORKSPACE/repo-init.log" 2>&1; then
      cat "$WORKSPACE/repo-init.log"
      tail -c 1500 "$WORKSPACE/repo-init.log" | python3 -c \
        'import sys; print("::error::repo init failed: " + sys.stdin.read().replace("%","%25").replace("\r","%0D").replace("\n","%0A"))'
      exit 1
    fi
    cat "$WORKSPACE/repo-init.log"
  fi
  mkdir -p .repo/local_manifests
  cp "$WORKSPACE/manifests/m12.xml" .repo/local_manifests/m12.xml
  # Shallow, current-branch-only sync to fit the free runner disk.
  # One retry: transient network failures are common on huge syncs.
  repo sync -c --no-tags --no-clone-bundle --optimized-fetch --prune \
    --force-sync -j8 || \
  repo sync -c --no-tags --no-clone-bundle --optimized-fetch --prune \
    --force-sync -j4
  echo "== source size =="
  du -sh "$SRC_DIR" .repo 2>/dev/null || true
  report_disk
}

build_rom() {
  cd "$SRC_DIR"
  # Free the git object store before building; lunch (unlike breakfast)
  # does not need repo, and all device dependencies are already synced
  # via the local manifest.
  echo "== pruning .repo object store =="
  rm -rf .repo/projects .repo/project-objects
  report_disk

  export USE_CCACHE=1
  export CCACHE_DIR="${CCACHE_DIR:-$WORKSPACE/.ccache}"
  # Cap ccache small: disk, not RAM, is the binding constraint.
  export CCACHE_MAXSIZE="2G"
  if command -v ccache >/dev/null 2>&1; then
    export CCACHE_EXEC="$(command -v ccache)"
    ccache -M "$CCACHE_MAXSIZE" || true
    ccache -s || true
  fi
  # Keep the build within the 16 GB runner RAM.
  export ANDROID_JAVA_HOME="${ANDROID_JAVA_HOME:-}"
  unset ANDROID_JAVA_HOME

  # platform_testing must stay synced (run 11: sts_defaults,
  # rdroidtest.defaults and tradefed_errorprone_defaults are defined
  # there), but its automotive vsock proxy depends on cuttlefish_base
  # from the trimmed device/google/cuttlefish (run 10 sole error).
  # Drop that one test-tool Android.bp so soong analysis passes;
  # nothing in a phone build needs it.
  if [ -f platform_testing/tools/automotive/proxy/Android.bp ]; then
    echo "== dropping platform_testing automotive proxy Android.bp =="
    rm -f platform_testing/tools/automotive/proxy/Android.bp
  fi

  # Same pattern, wider (runs 14-15): platform_testing test leaves
  # depend on trimmed host test infra ("tradefed" from
  # platform/tools/tradefederation, "loganalysis" from
  # platform/tools/loganalysis). platform_testing is synced only
  # for its defaults definitions (libraries/); its tests/ subtree
  # is host/device test cases a phone build does not need, so drop
  # every Android.bp under platform_testing/tests instead of
  # restoring the whole tradefederation tree or fixing leaves one
  # run at a time.
  if [ -d platform_testing/tests ]; then
    echo "== dropping platform_testing/tests Android.bp files =="
    find platform_testing/tests -name Android.bp -delete
  fi

  ls -la build/envsetup.sh build/make/core/envsetup.mk
  # envsetup.sh is not nounset-safe: with set -u its _gettop_once
  # dies on unbound $TOP (run 5 build step, 9 seconds).
  set +u
  # shellcheck disable=SC1091
  source build/envsetup.sh
  # LineageOS 21 (Android 14) requires <product>-<release>-<variant>;
  # run 6 died here: "Invalid lunch combo: lineage_m12-userdebug".
  # The only release config on lineage-21.0 is ap2a (verified in
  # LineageOS/android_build_release@lineage-21.0 release_config_map.mk).
  lunch "lineage_${DEVICE}-ap2a-userdebug"
  set -u
  report_disk
  mka bacon -j"$(nproc)"
  report_disk
  ls -lh "out/target/product/${DEVICE}"/lineage-*.zip
  if command -v ccache >/dev/null 2>&1; then
    ccache -s || true
  fi
}

case "${1:-}" in
  sync) sync_sources ;;
  build) build_rom ;;
  *) echo "usage: $0 sync|build" >&2; exit 2 ;;
esac
