#!/usr/bin/env bash
# Cloud build trial: unmodified LineageOS 21 for Galaxy M12 (m12).
# Usage: build.sh sync | build
set -Eeuo pipefail

# Surface the exact failing command as a public annotation: job logs
# need admin rights, annotations do not.
trap 'rc=$?; echo "::error::build.sh failed (exit $rc) at line $LINENO: $BASH_COMMAND"' ERR

LINEAGE_BRANCH="${LINEAGE_BRANCH:-lineage-21.0}"
DEVICE="${DEVICE:-m12}"
WORKSPACE="${GITHUB_WORKSPACE:-$PWD}"
SRC_DIR="$WORKSPACE/lineage"

report_disk() {
  echo "== disk =="
  df -h "$WORKSPACE" / /mnt 2>/dev/null || df -h
  free -h || true
}

sync_sources() {
  set -x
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
  export CCACHE_MAXSIZE="${CCACHE_MAXSIZE:-5G}"
  if command -v ccache >/dev/null 2>&1; then
    export CCACHE_EXEC="$(command -v ccache)"
    ccache -M "$CCACHE_MAXSIZE" || true
    ccache -s || true
  fi
  # Keep the build within the 16 GB runner RAM.
  export ANDROID_JAVA_HOME="${ANDROID_JAVA_HOME:-}"
  unset ANDROID_JAVA_HOME

  # shellcheck disable=SC1091
  source build/envsetup.sh
  lunch "lineage_${DEVICE}-userdebug"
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
