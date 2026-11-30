# Galaxy A50 — One UI 9 / Android 17 port (S26 FE system)

Port of the Samsung Galaxy S26 FE system (SM-S741B, Android 17 / One UI 9.0, build `S741BXXS2AZI3`)
to the Galaxy A50 (Exynos 9610, Mali-G72), running on the 4.14 **Ultimate Kernel A50**.

**v2.0:** the vendor is rebuilt entirely from **official Samsung firmware** — Galaxy A50
(A505F/A505G), Galaxy M21 (M215F, modem) and Galaxy S26 FE (S741B), plus A51 camera framework —
and hash-verified file by file (`tools/vprove2.sh`). No files from other custom ROMs.

**v2.2** ([download](https://www.revenuerocketpro.com/rom) · [Drive](https://drive.google.com/file/d/1N0VgxXIKCehcHYEJ8fSbXhVG-uOEj8l7/view?usp=sharing), MD5 `6ac40af5edaa633f5ebcb1a5ab83f0ef`):
Ultimate ROM app (OTA updates, Ultimate Settings, bug reports), call recording + CSC features, memory/multitask tweaks,
little-core background scheduling, extra floating features, language-reset fix. Details in [PATCHES.md](PATCHES.md).

**v2.1** ([download](https://drive.google.com/file/d/1GMFVW64Ii0dZPJ7IhenviOEzeaKWfdvl/view?usp=sharing), MD5 `c21f5a944e31f2f44a2083152878b3d8`):
AROMA-Next touch installer, S26 FE CSC on the A50 (fixes the idle-heat carrier loop), A50 hardware floating features,
per-app Google choices. Details in [PATCHES.md](PATCHES.md).

> This repo is the **port kit**: kernel patch, patch tools, configs and notes.
> It contains **no Samsung firmware or proprietary binaries** — bring your own S26 FE system and A50 vendor.

## Status

| Working | Notes |
|---|---|
| Boot, One UI 9 home, Settings | Smoother than stock A50 |
| Wi-Fi, networking, DNS, BPF | needs kernel LPM-trie backport + tethering APEX patches |
| Bluetooth (on / scan / pair) | `libbluetooth_jni.so` VaultKeeper loop skipped |
| Audio | 32-bit support restored for the A50 32-bit audio HAL |
| Calls / SIM, SD card, USB OTG | v2.0: official M21 RIL (dual SIM), SIM manager shows both physical slots; sdfat `time_offset` accepted in kernel |
| Camera | Samsung Camera app: own A50 M12 port (see camera/). Vendor camera stack: stock Samsung firmware only (A50 HAL/core/sensor files + A51 Android 13 framework), hash-verified |
| GPU | SkiaGL, Mali-G72 GLES 3.2 |
| Smart View | fixed in v1.2 — libstagefright code cave converts 64-bit WFD metadata for the 32-bit A50 OMX encoder (see below) |
| Root | Chosen at install: SukiSU-Ultra, KernelSU or APatch |
| Installer | v2.1: AROMA-Next touch installer (volume-key fallback); zip must stay under 4 GB |
| CSC / carrier | v2.1: S741B OWO + OXM CSC in /system/etc/ur_csc, bind-mounted on /optics and /prism; other codes fall back to EUX |
| Chrome, Play Store (+ self-update), Play Services | GMS in /system, **product partition empty**; v2.0 fingerprint fix (Play sign-in, Chrome updates) |

| Not working / untested | |
|---|---|
| Mobile data, VoLTE / Wi-Fi calling | untested with an active SIM; v2.1 adds the CSC carrier config these need |

## Partition layout

| Partition | Image |
|---|---|
| boot | Ultimate Kernel A50 (`./build_ultimate.sh`), patched with APatch |
| system | S26 FE system, modified (EROFS, lz4hc) |
| vendor | rebuilt from official Samsung firmware (A50 / M21 / S26 FE / A51), EROFS |
| product | **empty** 4 KB EROFS (old product contents break zygote / duplicate GMS) |

## Kernel (4.14) changes — `kernel/mint14_all_changes.patch`

- `kernel/bpf/lpm_trie.c`: backport of upstream 4.16 `trie_get_next_key` (BpfNetMaps needs it; stub returned ENOTSUPP 524)
- `CONFIG_RT_GROUP_SCHED` off + `kernel/sched/rt.c` build fixes
- `fs/sdfat`: accept and ignore `time_offset=%d` (USB OTG/exFAT mounts from Android 17 vold)
- SELinux permissive; `KALLSYMS(_ALL)=y`

## System changes

**Framework**
- `framework-res.apk` string defaults patched (tools/fixres.py) — overlays in /system are not applied
  for these framework configs on this port, so set them directly:
  - `config_servicesExtensionPackage` → `com.google.android.ext.services`
  - `config_defaultModuleMetadataProvider` → `com.google.android.modulemetadata`
- `app/com.google.android.modulemetadata` + `ModuleMetadataGoogleOverlay` added
- build.prop additions:
  ```
  dalvik.vm.dex2oat64.enabled=true
  persist.sys.disable_rescue=true
  ro.setupwizard.mode=DISABLED
  persist.sys.setupwizard=FINISH
  wlan.wfd.hdcp=disable
  ```
- `etc/init/zz-bootlog.rc`: one-shot `setupdone` service (provisioned flags, `hidden_api_policy=1`,
  installs `/system/etc/preinst/*.apk` once)
- `etc/init/media.codeclist.generator.rc`: add `seclabel u:r:mediaserver:s0`
  (otherwise mediaserver hangs → storage/SMS hang)
- init.rc: `trigger load-bpf-programs` enabled

**APEX**
- `com.google.android.tethering` (capex): netbpfload kernel-version checks (4) → `b`,
  resolver/clat abort nops, service-connectivity dex patches (ringbuf listener disabled — no BPF ringbuf on 4.14).
  Re-signed with own key, original salt; outer `apex_manifest.pb` root digest updated; APK Sig Block kept.
- `com.android.runtime`: merged A17 64-bit + A16 32-bit (linker, bionic, crash_dump32) for 32-bit HALs;
  signing block restored.
- `com.android.bt`: `libbluetooth_jni.so` @0x7aa8d0 `cbz x0` → `b 0x7aa8c4` (skip VaultKeeper read loop, fixes BLE_START_TIMEOUT)
- After changing a capex: clear `/data/apex/decompressed`.

**Libraries**
- `/system/lib` from A16 (761 files) for 32-bit support; `bin/linker` → runtime APEX linker
- `lib64/libstagefright.so` @0xf3118: `mov w2,#0x200` → `mov w2,#0xff`
  (Samsung `ACodec::reconfigEncoder4OtherApps` freads 512 bytes into a 255-byte buffer → FORTIFY abort in remotedisplay)

**Apps**
- Removed: SecSetupWizard, SetupWizard, SamsungDeviceHealthManagerService
- Restored (debloat went too far → "Device locked" screen): telephony/Knox apps incl. CIDManager,
  CarrierDefaultApp, SimAppDialog, KnoxCore …
- Restored `app/AllshareMediaShare` (Nearby Service — needed by Smart View)
- GmsCore.apk taken from the 8.5 (A16) product - the S26 FE product only ships the AndroidPlatformServices sub-module, so clean installs bootlooped without it (fixed in v1.1)
- Added from S26 FE product: Chrome64, TrichromeLibrary64, WebViewGoogle64, Phonesky, GmsCore,
  product-* permission/sysconfig xmls (NOT `product-google-staged-installer-whitelist.xml` → "Multiple modules installers")

## Vendor changes
- audio HAL, camera provider, OMX rc files re-enabled; audio HAL entries restored in vintf manifest
- Camera stack rebuilt from stock Samsung firmware: A50 (A505G) HAL, libexynoscamera3, libFacePreProcessing, sensor setfiles + fimc firmware; A51 (A515FXXU8HWI1) Android 13 camera framework, provider and unihal apex (fixes empty JPEG / Exif 0x0 thumb)

## v2.0 changes

**Vendor provenance** — every vendor file traced by MD5 to official firmware (`tools/vprove2.sh`):
`stock(clean)=99, third-party=0`. The remaining files are the ROM's own configs/edits.

**Modem (official Galaxy M21 SM-M215F, Android 12)** — Exynos 9610 / 9611 share the modem family.
- `rild`, `libsec-ril`, `libsecril-client`, `libril_sem`, `librilutils` and the radio HIDL interface libs from M21
- Radio manifest rebuilt from M21's own HAL declarations (`IRadio@1.4`, `radio.config@1.1`, `ISehRadio@2.2`)
- RIL startup from M21: `init.vendor.rilchip.rc` (two rild instances, one per SIM) and `init.vendor.rilcommon.rc` + M21 `secril_config_svc`
- The Android 17 framework accepts `IRadio@1.4` — @1.6 is not required.

**Bluetooth** — consistent A505F stack: `android.hardware.bluetooth@1.0-service`, `-impl` (vendor) and
`android.hardware.bluetooth@1.0.so` (from A505F system). Mixing versions crashes the BT HAL.

**TEE / sensors** — trustlets and `libsensorndkbridge` from A505G; 4 S26 FE-only trustlets dropped
(they can't load on the A50 TEE).

**SIM manager (system)** — the S26 FE declares `android.hardware.telephony.euicc(.mep)`; with it,
Samsung's SIM manager uses its 1-physical-SIM + eSIM layout and never draws physical slot 2.
The `<feature>` lines were removed from `privapp-permissions-com.samsung.euicc*.xml`
(the A50 has no eSIM). Vendor build.prop additions: `config/v2.0/vendor_build.prop.additions`.

**Build fingerprint** — the boot ramdisk set `ro.build.*` to eng/test-keys placeholders
(Android "99.87.36"), so Play sign-in failed and Chrome broke after updates.
Fixed with a post-fs-data resetprop installed by firstboot: `config/v2.0/ur_firstboot_fpfix.sh`.

**Installer** — install choices are now saved with explicit mounts + `sync` and the result is shown
("Install options saved (cache: ok, data: ok)"); before, ADB-sideload installs lost them (APatch only).

**Boot logo** — `up_param` `logo.jpg` / `svb_orange.jpg` replaced (1080x2340 baseline JPEG).

## Smart View — how it was fixed (v1.2)
1. Nearby Service missing → restore AllshareMediaShare ✔
2. HDCP trustlet refused by TEE (unlocked bootloader) → `wlan.wfd.hdcp=disable` ✔
3. remotedisplay FORTIFY abort → libstagefright patch ✔
4. Black screen (`MediaCodec: buffer offset and size goes beyond the capacity: size=24, cap=12`) —
   64-bit WFD sends 64-bit `VideoNativeMetadata` to the A50's **32-bit-only** OMX service
   (`OMX.Exynos.AVC.Encoder`), and WFD only accepts hardware encoders →
   libstagefright patches ✔ (see PATCHES.md, v1.2): DynamicANWBuffer size 12 → 24 (0xdc11c) and a
   28-instruction code cave in `ACodec::BaseState::onInputBufferFilled` (0xcc7a0) that converts the
   64-bit metadata to a GraphicBuffer before `emptyBuffer`.

## Build
See `build.sh`. EROFS images via SuperR's `mkfs.erofs` with fs_config / file_contexts.
New files need fs_config + file_contexts entries (`tools/addcfg.py <subdir>`); blank lines break mkfs.

## Tools
- `tools/vprove2.sh` — classify vendor files: stock / third-party ROM / neither (MD5)
- `tools/modemswap.sh` — save / flip the vendor modem file set for A/B tests
- `tools/simcap.sh` — capture props + SIM manager log and diff two setups
- `tools/mcheck.sh` — extract a firmware's vendor and match modem files
- `tools/fixres.py` — set string resources in framework-res.apk (keeps signing block)
- `tools/addcfg.py` — add fs_config / file_contexts entries for new paths
- `tools/why.sh` — summarize a boot log (zygote / system_server / native crashes)
- `tools/sv.sh` — Smart View / WFD log filter

## Lessons
- Don't flash an old ROM's product partition under a new system: its A16 flags/props broke zygote (`SystemServiceRegistry` NoClassDefFoundError).
- Changing `ro.vendor.build.fingerprint` triggers an "upgrade" boot path — caused watchdog/boot hangs; leave it. The "internal problem" dialog is harmless.
- Keep a known-good image set before every experiment.

## Changelog
- v2.2: Ultimate ROM app (OTA updater with saved install options, Ultimate Settings, one-tap bug report), call recording and CSC features, memory/multitask tweaks (credit lecilo2605), background tasks on little cores, 0.75x animations, extra floating features from the A20 file, fixed language reset after reboot
- v2.1: AROMA-Next touch installer, individual Google app choices, CSC fix (idle heat / quick panel lag from carrier-feature loop; big cores 65 C -> 38 C), CSC language follows SIM (English without SIM), A50 floating features (60 Hz, no wireless charging, A50 FCC ID / charger rating, no punch-hole VI)
- v2.0: vendor rebuilt from official Samsung firmware (M21 modem, A505F BT, A505G TEE), SIM manager dual-SIM fix, Play sign-in / Chrome fingerprint fix, installer root-choice fix, new boot logo
- v1.5.x: stock camera vendor stack, root choice at install (SukiSU / KernelSU / APatch), kernel v3.0
- v1.4: Samsung Camera, dual speaker, Gallery fix
- v1.3: install options menu (volume keys), swipe gestures fixed, Samsung Clock added
- v1.2: Smart View, fingerprint, Play Services/WebView fix, odsign/ART fix, f2fs + ext4 data, Messages/Galaxy Store/Wallpapers, Shelter
- v1.1: GmsCore fix
See PATCHES.md for details.
