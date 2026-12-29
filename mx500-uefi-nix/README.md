# Crucial MX500 M3CR046 UEFI launcher

![Hallucinated Slop](https://img.shields.io/badge/%E2%80%94_Hallucinated%20Slop_%E2%80%94-red)

A workaround for the [borked bootloader](https://hints.jeb.be/2024/06/27/upgrade-the-firmware-of-crucial-mx500-ssd/) in the [M3CR046_ISO.iso](https://www.crucial.com/support/ssd-support/mx500-support#accordion-634db2c7d3-item-ab23a010f7) Crucial firmware update.

Extensively tested under laboratory conditions with a broad cohort (N=1)

Their bootloader was fucked so you need to swap it for a new one, keeping
everything else the same. If your storage controller isn't supported by their
kernel, you'll need to make more extensive changes.

If you don't have Nix, you can reproduce the steps by hand.

---

## Slop Instructions

Build on x86-64 Linux with Nix flakes. Supply the original ISO from Crucial’s
M3CR046 download, not the ZIP. Keep it outside this directory.

```sh
nix-store --add-fixed sha256 /path/to/M3CR046_ISO.iso
nix build
```

The flake requires the exact ISO by SHA-256. It embeds the unchanged kernel
and initramfs (including the firmware and updater) in standalone GRUB. The
build checks that the EFI file matches the hardware-tested binary byte for byte.
Run `nix build --rebuild` to repeat the build and compare outputs.

Copy the **EFI** directory from `result/` to the root of an empty FAT32 USB
stick. The file should be at `EFI/BOOT/BOOTX64.EFI`. Boot in x86-64 UEFI mode
with Secure Boot off; this loader is unsigned.

**Pressing Enter can start flashing without another prompt.** Back up first,
disconnect other drives if practical, and keep power stable. This ISO lists
only MX500 firmware M3CR043, M3CR044 and M3CR045 as eligible.
