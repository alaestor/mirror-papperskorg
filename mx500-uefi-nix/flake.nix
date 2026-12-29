{
  description = "Standalone x86-64 UEFI launcher for Crucial MX500 M3CR046";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/cdaea047fcab9e534ffff5011e32872ec500665d";
    flake-parts.url = "github:hercules-ci/flake-parts";
    flake-parts.inputs.nixpkgs-lib.follows = "nixpkgs";
  };

  outputs = inputs: inputs.flake-parts.lib.mkFlake { inherit inputs; } {
    systems = [ "x86_64-linux" ];

    perSystem = { system, ... }:
      let
        pkgs = import inputs.nixpkgs {
          inherit system;
          config.allowUnfreePredicate = pkg: builtins.elem pkg.name [
            "M3CR046_ISO.iso" "mx500-uefi-M3CR046"
          ];
        };
        iso = pkgs.requireFile {
          name = "M3CR046_ISO.iso";
          hash = "sha256-AGVQv7SCOGmPYDcQTO9V1u/AoKDY21o3d/jNDE24gNA=";
          message = "Run nix-store --add-fixed sha256 /path/to/M3CR046_ISO.iso with the original Crucial ISO.";
        };
      in {
        packages.default = pkgs.runCommand "mx500-uefi-M3CR046" {
          nativeBuildInputs = [ pkgs.grub2_efi pkgs.libarchive ];
          meta.license = pkgs.lib.licenses.unfree;
          allowSubstitutes = false;
        } ''
          bsdtar -xf ${iso} boot/vmlinuz64 boot/corepure64.gz
          mkdir -p "$out/EFI/BOOT"
          export SOURCE_DATE_EPOCH=1
          grub-mkstandalone -O x86_64-efi \
            --locales= --fonts= --themes= \
            --modules="normal linux efi_gop" \
            --install-modules="normal linux efi_gop" \
            -o "$out/EFI/BOOT/BOOTX64.EFI" \
            boot/grub/grub.cfg=${./grub.cfg} boot/vmlinuz64 boot/corepure64.gz

          # Require the exact EFI binary tested on the ASUS Z790-Plus WiFi D4.
          echo "83a432f6df0d0fb312b0b27a3256bc83965fb30382e7a7a796f4ee596f00439d  $out/EFI/BOOT/BOOTX64.EFI" | sha256sum -c -
        '';
      };
  };
}
