# TODO Koppie Linux — status

**Status: SEMUA fix profile SELESAI. Aman buat `./build.sh`.**

## Bug round 1 — SUDAH FIX (jangan diulang)
1. `getty@tty1.service.d/` dihapus (tabrakan sama SDDM); tty2 dipertahankan
2. 10 symlink service rusak dihapus (hv_*/vmware/vbox/cloud-init)
3. sisa systemd-networkd dihapus (kita pakai NetworkManager)
4. `/etc/shadow` user `live`: field2 `!` → kosong (bisa login setelah logout)
5. `motd`: `iwctl` → `nmcli`
6. sshd: tambah `PermitEmptyPasswords no`

## Bug round 2 — SUDAH FIX (jangan diulang)
7. `os-prober` nambah di `packages.x86_64` (line 81) → deteksi Windows/dualboot idup
   (`grubcfg.conf` udah set `GRUB_DISABLE_OS_PROBER=false`, tanpa ini percuma)
8. `iwd` dihapus (NM pakai wpa_supplicant, motd udah `nmcli`)
9. **Sync db ISO**: seed `core.db`+`extra.db`+`koppie.db` di `airootfs/root/syncdb/`
   + service `koppie-seed-syncdb.service` (enabled) → sistem hasil install langsung
   bisa `pacman -S koppie-*` TANPA `-Syy` dulu. Idempoten, gak nimpa `pacman -Syy`.
10. `customize_airootfs.sh` section 8: patch paket `calamares-config-koppie` pasca-pacstrap
    - buang command `sed` URL mati di `shellprocess.conf`
    - 4 tombol branding `maularaihan-git` (404) → `KoppieLinux/koppie-repo`
    - `productWallpaper` → `/usr/share/wallpapers/koppie/wallpaper.png` (yang beneran ada)
    - Alasan patch di script: `_make_custom_airootfs` jalan SEBELUM pacstrap
      (mkarchiso 1861 vs 1862) → file `airootfs/` gak bisa nimpa file paket.
11. `packages.aarch64` disamain sama `packages.x86_64` (124 paket)

## Keputusan user
- `base-devel` + `yay` **DIPERTAHANKAN** (392 MB uncompressed / ~157 MB di ISO;
  AUR di koppie-software-centre jalan full)
- PKGBUILD `calamares-config-koppie` **dibikin ulang** (yang lama hilang —
  `koppie-aur` ilang, GitHub cuma nyimpen binari)

## BELUM: build ARM (nanti, SETELAH x86 sukses)
Catatan waktu bikin `packages.aarch64` beneran — paket ini x86-only / perlu adaptasi:
| Paket | Ganti jadi |
|---|---|
| `amd-ucode`, `intel-ucode` | hapus (gak ada di ARM) |
| `memtest86+`, `memtest86+-efi` | hapus (x86-only) |
| `syslinux` | hapus (BIOS x86; ARM pakai UEFI/GRUB) |
| `linux-lts`, `linux-lts-headers` | `linux-aarch64` (+headers) — **nama kernel beda, semua rujukan `vmlinuz-linux-lts` harus ikut** (profiledef, unpackfs, grub, koppie-archiso-hookfix) |
| `calamares` | belum ada build aarch64 (lihat TODO di KoppieLinux/koppie-build-arm) |
| `koppie-driver-manager`, `koppie-update-manager` | pakai varian `-arm` (udah ada di `koppie-repo/aarch64`) |

## Setelah build
1. Cek ukuran ISO < 2147483648 bytes (limit GitHub)
2. QEMU test:
   `qemu-system-x86_64 -m 4G -smp 2 -enable-kvm -cdrom /home/raihan/build/iso/koppie-*.iso -boot d -vga virtio -display gtk`
3. Test di live: `pacman -S koppie-software-centre` harus langsung ketemu (tanpa `-Syy`)
4. Test install: dualboot deteksi Windows (os-prober), `pacman -S koppie-*` di sistem hasil install
5. Upload ke GitHub Releases
