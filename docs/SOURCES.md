# Sources and limits / المصادر والحدود

## ROM sources (fetched at build time, not redistributed here)

- LineageOS 21.0 manifest: https://github.com/LineageOS/android (branch `lineage-21.0`)
- Device tree: https://github.com/galaxym12development/android_device_samsung_m12 (`lineage-21`)
- Common tree: https://github.com/galaxym12development/android_device_samsung_m12-common (`lineage-21`)
- Vendor blobs: https://github.com/galaxym12development/android_vendor_samsung (`lineage-21`)
  — mostly closed-source Samsung files, no declared license; fetched from
  the original source during CI, never copied into this repository.
- Kernel: https://github.com/galaxym12development/android_kernel_samsung_exynos850 (`android-14.0`)
- IMS app: https://github.com/galaxym12development/android_packages_apps_ims (`lineage-21`)
- LineageOS dependencies declared by the common tree:
  `android_device_samsung_slsi_sepolicy`, `android_hardware_samsung`,
  `android_hardware_samsung_slsi_libbt`,
  `android_hardware_samsung_slsi_scsc_wifibt_wifi_hal`,
  `android_hardware_samsung_slsi_scsc_wifibt_wpa_supplicant_lib`
  (all `lineage-21`).
- Developer build page: https://crsvt.vercel.app/device/m12/lineage-21
- Developer XDA thread: https://xdaforums.com/t/rom-14-unofficial-volte-lineageos-21-for-samsung-galaxy-m12-sm-m127g.4804103/

The base ROM was tested by its developer on the SM-M127G only.
SM-M127F, NFC, extra cameras and Algerian VoLTE are unconfirmed.

## touchHLE (planned, not yet integrated)

- https://github.com/touchHLE/touchHLE — MPL-2.0 code, official binaries
  GPL-3.0-or-later. Runs some early iPhone games only
  (iPhone OS 2.x / 3.x / iOS 4.0.x), with legally owned, decrypted IPA
  files. No modern iOS apps.

## CI approach references

- GitHub-hosted runners: 4 cores, 16 GB RAM, 14 GB SSD documented,
  6-hour job limit; public repositories get free standard runners.
  https://docs.github.com/en/actions/reference/runners/github-hosted-runners
- LineageOS build requirements (64 GB RAM / 400 GB disk recommended):
  https://wiki.lineageos.org/devices/ingot/build/
- AOSP setup guidance: https://source.android.com/docs/setup/start
- Known community practice for ROM builds on free runners, applied here
  with our own steps (no third-party cleanup actions): delete large
  preinstalled toolchains, add swap on the temp disk, shallow
  `repo init --depth=1` + current-branch-only sync, prune the `.repo`
  object store before building, cap ccache to the free cache quota.
  Example projects consulted:
  https://github.com/rolexf-panel/Lazy-GSI-Builder

## Limits

- A successful cloud build does not prove the ROM boots on SM-M127F.
- The ROM zip (~955 MB) exceeds the free artifact storage quota;
  artifact upload is best-effort in this trial.
- No flashing, no bootloader unlock, no release publishing in this phase.
