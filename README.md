# PPSSPP 2.0 for spruceOS on TrimUI

Experimental native ARM64 builds for TrimUI Smart Pro S and original Smart Pro.

## Why this project exists

I started this project so owners of the TrimUI Smart Pro and Smart Pro S can enjoy the latest PPSSPP releases on their handhelds without being limited to older emulator builds. One of my main goals is to bring the original PSP experience to these devices, including the XMB and the ability to watch UMD movies, not just play PSP games.

I want to make these features accessible to the handheld community and share the progress as compatibility improves. Hopefully, the spruceOS developers will be able to integrate updated PPSSPP builds and UMD Video support into future spruceOS releases, making these separate builds unnecessary. Until then, this project aims to bridge that gap and contribute to the community.

[Downloads and release notes](https://github.com/raustoman-ctrl/PPSSPP-SmartProS/releases)

| Device | Status | Executable |
| --- | --- | --- |
| Smart Pro S | Vulkan and OpenGL ES available as separate builds; games, controls, audio, XMB, UMD playback and reboot tested on Vulkan | PPSSPPSDL_SmartProS |
| Smart Pro | Vulkan, menu, audio, XMB and UMD playback confirmed with Build #3; OpenGL not supported in this build | PPSSPPSDL_TrimUI |

## Installation

Back up Emu/PSP and your PSP saves/configuration on the microSD card. Download the ZIP for your exact model, extract it and the enclosed tar.gz, and replace the corresponding executable and assets in Emu/PSP. Restore the backup if launch fails.

Preview 3 includes an optional `apply-preview-settings.sh` script. Copy it to the SD card root and, with PPSSPP closed, run as root over SSH:

```sh
# Original Smart Pro
sh /mnt/SDCARD/apply-preview-settings.sh SmartPro vulkan
# OR Smart Pro S Vulkan
sh /mnt/SDCARD/apply-preview-settings.sh SmartProS vulkan
# OR Smart Pro S OpenGL alternative
sh /mnt/SDCARD/apply-preview-settings.sh SmartProS opengl
```

The script backs up and updates the selected model's default and existing live configuration, and adds a shared-memory hook unless an earlier workaround is present. Restore the original app launcher if you used a diagnostic launcher. The new installer script is not yet hardware-tested; manual steps below remain available. It does not change saves, firmware, controller mappings or other models' configurations.

### Recommended UMD movie settings

The following settings significantly improved UMD playback on the original Smart Pro. They are a suggested starting point for the S, not a universal game performance profile.

| Setting | Value |
| --- | --- |
| Backend | Vulkan (both models); separate OpenGL ES alternative for Smart Pro S |
| PSP system clock speed | Auto (0 MHz) |
| Rendering resolution | 1x PSP |
| Frame skipping / Auto FrameSkip | Off |
| VSync | On, if exposed |
| Low latency display | Off, if exposed |
| Render duplicate frames | On |
| Skip buffer effects | Off |

The original Smart Pro startup freeze was resolved in Build #3 by supplying a 60 Hz display refresh rate to SDL3's offscreen video driver and guarding PPSSPP's refresh-rate calculations. The direct Vulkan display path is retained and has also been successfully tested on the Smart Pro S, including gameplay, controls, audio, UMD playback and launch after reboot. The Vulkan builds force their backend; the S OpenGL alternative requires swapping the executable, not just changing the settings. See [the successful build](https://github.com/raustoman-ctrl/PPSSPP-SmartProS/actions/runs/48631835154).

## PSP firmware 6.61 and UMD Video

The handheld's native EBOOT.PBP installation did not work in initial Smart Pro S testing. The following workaround was confirmed on a Smart Pro S:

1. Install official PSP firmware 6.61 in PPSSPP 2.0 on a Windows PC. Use the same PSP model setting as the handheld.
2. Open the PC emulator's memory stick folder and locate PSP/NAND.
3. Shut down the handheld, back up any existing NAND and copy the complete NAND folder to `Saves/.config/ppsspp/PSP/` on the spruceOS microSD card.
4. Start PPSSPP and launch the XMB from Settings > System > PSP firmware (XMB).
5. For UMD Video, open the pause menu, choose Insert UMD, select your UMD Video image and play it from the XMB Video column. Upstream PPSSPP also supports directly launching UMD Video images.

Firmware is not bundled. Obtain it yourself using the official [PPSSPP firmware/XMB guide](https://www.ppsspp.org/docs/getting-started/how-to-run-the-xmb/). See the [UMD Video guide](https://www.ppsspp.org/docs/reference/umd-video/) for playback details. XMB and UMD playback have been confirmed on both models; the original Smart Pro requires Build #3 or later and the shared-memory fix. Broader UMD compatibility remains unverified.

## Both models: XMB / UMD Video crash on spruceOS 4.7.0

**Confirmed fix (December 10, 2026):** After updating spruceOS, PPSSPP 2.0 still opened and recognized installed firmware 6.61, but launching the XMB or a UMD Video returned to the frontend. The launcher recorded a native Linux bus error (SIGBUS) during firmware module loading. On the affected Smart Pro S, `/dev/shm` was limited to 64 MiB. Raising it to 256 MiB restored XMB and UMD Video operation on hardware, without changing the executable or NAND.

The original Smart Pro subsequently exhibited the same SIGBUS during firmware boot. Remounting `/tmp/shm` at 256 MiB also restored XMB operation on hardware. This temporary fix is confirmed on both devices.

PPSSPP uses POSIX shared-memory mappings for PSP memory ([upstream source](https://github.com/hrydgard/ppsspp/blob/v2.0/Common/MemArenaPosix.cpp)). A tmpfs capacity limit can cause SIGBUS when a mapped page cannot be backed. The reason the affected installation had a 64 MiB limit has not been established.

### Temporary fix (SSH)

Enable SSH in spruceOS and connect as the administrative user. From the handheld shell:

```sh
# Smart Pro S
df -h /dev/shm
mount -o remount,size=256M /dev/shm
df -h /dev/shm

# Original Smart Pro (instead)
df -h /tmp/shm
mount -o remount,size=256M /tmp/shm
df -h /tmp/shm
```

Run the mount command with root privileges. Only increase the limit if it is below 256 MiB. This is a maximum capacity, not an immediate 256 MiB RAM allocation. Test XMB and UMD Video before rebooting; the remount is temporary.

### Persistent launcher workaround

Back up `spruce/scripts/emu/lib/ppsspp_functions.sh` on the SD card. Immediately after the line `run_ppsspp() {`, insert the following (once only). This is the version confirmed on the affected Smart Pro S after reboot on December 10, 2026:

```sh
    if [ "$PLATFORM" = "SmartProS" ]; then
        mount -o remount,size=256M /dev/shm
    fi
```

Check shell syntax over SSH:

```sh
sh -n /mnt/SDCARD/spruce/scripts/emu/lib/ppsspp_functions.sh
```

For the original Smart Pro, use `SmartPro` in place of `SmartProS` and `/tmp/shm` in place of `/dev/shm`. The original model's persistent hook has not yet been confirmed after reboot. The optional Preview 3 setup script adds a guarded hook for both models and avoids shrinking an already larger limit.

The launcher sets the shared-memory limit to 256 MiB at each PPSSPP launch, including direct game launches. **The persistent workaround was confirmed successful after reboot on the affected Smart Pro S.** Apply this version only on an installation with a lower shared-memory limit; do not reduce an already larger limit. A future spruceOS update may overwrite the script; reapply if needed. Restore your backup to undo the change. The tested temporary remount remains available.

Do not reinstall firmware or delete NAND solely because of this crash. If the fix does not help, capture a fresh emulator log and report the crash.

## Known limitations

Experimental third-party port, not an official spruceOS or PPSSPP release. OpenGL on the original Smart Pro remains a development target. Both models have working Vulkan builds. Original Smart Pro game compatibility is not comprehensively tested. SDL2-specific save-and-quit/pause signal hooks are not yet ported; back up saves and exit using the emulator's normal controls. SDL3 3.4.22 uses the font-atlas fallback instead of SDL3_ttf.

## Community performance work and credits

Thanks to [Mahtab Uddin (mahtabctg)](https://gitlab.com/mahtabctg) for his [TG5050 Clean SD Setup](https://gitlab.com/mahtabctg/tsps_tg5050_sd). His project documents a custom PPSSPP GE-thread build and a [performance launcher](https://gitlab.com/mahtabctg/tsps_tg5050_sd/-/blob/main/SD-Card/Emus/PPSSPP/ppsspp_runner.py) that limits the emulator to CPU cores 4–7 in performance mode.

We have independently adapted that CPU-affinity idea for spruceOS in an optional [experimental performance script](scripts/enable-performance.sh). The existing PPSSPP 2.0 executable is unchanged. The script only affects Smart Pro S, intersects the target CPU mask with the launcher's allowed CPUs, falls back to ordinary scheduling if needed, and does not modify CPU/GPU clocks, fan settings, graphics drivers, firmware, controller mappings or saves. It is not yet hardware-tested and the performance benefit is not established.

To try it, download the script to the SD root, exit PPSSPP, and run as root over SSH:

```sh
sh /mnt/SDCARD/enable-performance.sh enable
```

Launch PPSSPP normally. Compare the same game and settings before and after. To return to normal scheduling:

```sh
sh /mnt/SDCARD/enable-performance.sh disable
```

A timestamped backup of the original launcher is created on installation. Restore it to remove the hook entirely. The script expects the spruceOS 4.7.x launcher layout and may need reinstalling after an OS update.

**Not yet integrated:** the separate graphics-emulation (GE) thread, custom GPU drivers, or the original project's CPU/GPU frequency profiles. We have not located the corresponding GE implementation source and will need to identify its original author and license before porting it to PPSSPP 2.0. No older PPSSPP executable or proprietary driver from that SD package has been redistributed.

## Build sources

- [PPSSPP v2.0](https://github.com/hrydgard/ppsspp/tree/v2.0)
- [spruceOS build infrastructure](https://github.com/spruceUI/PPSSPP-spruce)
- [SDL3](https://github.com/libsdl-org/SDL/tree/release-3.4.22)
- [Cloud workflows](.github/workflows)
