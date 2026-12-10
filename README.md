# PPSSPP 2.0 for spruceOS on TrimUI

Experimental native ARM64 builds for TrimUI Smart Pro S and original Smart Pro.

## Why this project exists

I started this project so owners of the TrimUI Smart Pro and Smart Pro S can enjoy the latest PPSSPP releases on their handhelds without being limited to older emulator builds. One of my main goals is to bring the original PSP experience to these devices, including the XMB and the ability to watch UMD movies, not just play PSP games.

I want to make these features accessible to the handheld community and share the progress as compatibility improves. Hopefully, the spruceOS developers will be able to integrate updated PPSSPP builds and UMD Video support into future spruceOS releases, making these separate builds unnecessary. Until then, this project aims to bridge that gap and contribute to the community.

[Download Preview 1](https://github.com/raustoman-ctrl/PPSSPP-SmartProS/releases/tag/v2.0-spruce-preview.1)

| Device | Status | Executable |
| --- | --- | --- |
| Smart Pro S | Game launch, firmware transfer and XMB/UMD playback confirmed; shared-memory workaround verified after reboot | PPSSPPSDL_SmartProS |
| Smart Pro | Compiles, but does not launch in initial hardware testing | PPSSPPSDL_TrimUI |

## Installation

Back up Emu/PSP and your PSP saves/configuration on the microSD card. Download the ZIP for your exact model, extract it and the enclosed tar.gz, and replace the corresponding executable and assets in Emu/PSP. Restore the backup if launch fails.

## PSP firmware 6.61 and UMD Video

The handheld's native EBOOT.PBP installation did not work in initial Smart Pro S testing. The following workaround was confirmed on a Smart Pro S:

1. Install official PSP firmware 6.61 in PPSSPP 2.0 on a Windows PC. Use the same PSP model setting as the handheld.
2. Open the PC emulator's memory stick folder and locate PSP/NAND.
3. Shut down the handheld, back up any existing NAND and copy the complete NAND folder to `Saves/.config/ppsspp/PSP/` on the spruceOS microSD card.
4. Start PPSSPP and launch the XMB from Settings > System > PSP firmware (XMB).
5. For UMD Video, open the pause menu, choose Insert UMD, select your UMD Video image and play it from the XMB Video column. Upstream PPSSPP also supports directly launching UMD Video images.

Firmware is not bundled. Obtain it yourself using the official [PPSSPP firmware/XMB guide](https://www.ppsspp.org/docs/getting-started/how-to-run-the-xmb/). See the [UMD Video guide](https://www.ppsspp.org/docs/reference/umd-video/) for playback details. The NAND transfer is verified on the Smart Pro S; original Smart Pro does not launch in initial hardware testing; broader UMD compatibility remains unverified.

## Smart Pro S: XMB / UMD Video crash on spruceOS 4.7.0

**Confirmed fix (December 10, 2026):** After updating spruceOS, PPSSPP 2.0 still opened and recognized installed firmware 6.61, but launching the XMB or a UMD Video returned to the frontend. The launcher recorded a native Linux bus error (SIGBUS) during firmware module loading. On the affected Smart Pro S, `/dev/shm` was limited to 64 MiB. Raising it to 256 MiB restored XMB and UMD Video operation on hardware, without changing the executable or NAND.

PPSSPP uses POSIX shared-memory mappings for PSP memory ([upstream source](https://github.com/hrydgard/ppsspp/blob/v2.0/Common/MemArenaPosix.cpp)). A tmpfs capacity limit can cause SIGBUS when a mapped page cannot be backed. The reason the affected installation had a 64 MiB limit has not been established.

### Temporary fix (SSH)

Enable SSH in spruceOS and connect as the administrative user. From the handheld shell:

```sh
df -h /dev/shm
mount -o remount,size=256M /dev/shm
df -h /dev/shm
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

The launcher sets the shared-memory limit to 256 MiB at each PPSSPP launch, including direct game launches. **The persistent workaround was confirmed successful after reboot on the affected Smart Pro S.** Apply this version only on an installation with a lower shared-memory limit; do not reduce an already larger limit. A future spruceOS update may overwrite the script; reapply if needed. Restore your backup to undo the change. The tested temporary remount remains available.

Do not reinstall firmware or delete NAND solely because of this crash. If the fix does not help, capture a fresh emulator log and report the crash.

## Known limitations

Experimental third-party port, not an official spruceOS or PPSSPP release. SDL2-specific save-and-quit/pause signal hooks are not yet ported; back up saves and exit using the emulator's normal controls. SDL3 3.4.22 uses the font-atlas fallback instead of SDL3_ttf.

## Build sources

- [PPSSPP v2.0](https://github.com/hrydgard/ppsspp/tree/v2.0)
- [spruceOS build infrastructure](https://github.com/spruceUI/PPSSPP-spruce)
- [SDL3](https://github.com/libsdl-org/SDL/tree/release-3.4.22)
- [Cloud workflows](.github/workflows)
