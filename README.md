# PPSSPP 2.0 for spruceOS on TrimUI

Experimental native ARM64 builds for TrimUI Smart Pro S and original Smart Pro.

[Download Preview 1](https://github.com/raustoman-ctrl/PPSSPP-SmartProS/releases/tag/v2.0-spruce-preview.1)

| Device | Status | Executable |
| --- | --- | --- |
| Smart Pro S | Game launch and firmware transfer confirmed on hardware | PPSSPPSDL_SmartProS |
| Smart Pro | Compilation successful; runtime testing pending | PPSSPPSDL_TrimUI |

## Installation

Back up Emu/PSP and your PSP saves/configuration on the microSD card. Download the ZIP for your exact model, extract it and the enclosed tar.gz, and replace the corresponding executable and assets in Emu/PSP. Restore the backup if launch fails.

## PSP firmware 6.61 and UMD Video

The handheld's native EBOOT.PBP installation did not work in initial Smart Pro S testing. The following workaround was confirmed on a Smart Pro S:

1. Install official PSP firmware 6.61 in PPSSPP 2.0 on a Windows PC. Use the same PSP model setting as the handheld.
2. Open the PC emulator's memory stick folder and locate PSP/NAND.
3. Shut down the handheld, back up any existing NAND and copy the complete NAND folder to `Saves/.config/ppsspp/PSP/` on the spruceOS microSD card.
4. Start PPSSPP and launch the XMB from Settings > Tools > PSP Firmware.
5. For UMD Video, open the pause menu, choose Insert UMD, select your UMD Video image and play it from the XMB Video column. Upstream PPSSPP also supports directly launching UMD Video images.

Firmware is not bundled. Obtain it yourself using the official [PPSSPP firmware/XMB guide](https://www.ppsspp.org/docs/getting-started/how-to-run-the-xmb/). See the [UMD Video guide](https://www.ppsspp.org/docs/reference/umd-video/) for playback details. The NAND transfer is verified on the Smart Pro S; original Smart Pro compatibility and broader UMD compatibility remain unverified.

## Known limitations

Experimental third-party port, not an official spruceOS or PPSSPP release. SDL2-specific save-and-quit/pause signal hooks are not yet ported; back up saves and exit using the emulator's normal controls. SDL3 3.4.22 uses the font-atlas fallback instead of SDL3_ttf.

## Build sources

- [PPSSPP v2.0](https://github.com/hrydgard/ppsspp/tree/v2.0)
- [spruceOS build infrastructure](https://github.com/spruceUI/PPSSPP-spruce)
- [SDL3](https://github.com/libsdl-org/SDL/tree/release-3.4.22)
- [Cloud workflows](.github/workflows)
