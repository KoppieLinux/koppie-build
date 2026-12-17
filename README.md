# Koppie Linux — ISO Build Profile

The official **archiso** profile for building the **Koppie Linux** ISO: Arch
Linux base, KDE Plasma desktop (themed), and an offline **Calamares** installer
that can dual-boot with Windows.

* **Kernel:** `linux-lts` only (every boot entry uses `vmlinuz-linux-lts`)
* **Boot:** hybrid — legacy BIOS via **Syslinux**, UEFI via **systemd-boot**
* **Live user:** `live` (autologin through SDDM), root shell on `tty2`
* **Languages:** English (US/UK), Indonesian, Russian (Cyrillic), Arabic
  (Hijaiyah) — English US is the primary locale
* **Size budget:** must stay **under 2 147 483 648 bytes (2 GiB)** — GitHub
  Releases hard limit

---

## 1. Prerequisites

An **Arch Linux (or Arch-based) x86_64** host with `sudo`:

```bash
sudo pacman -Syu --needed archiso base-devel git
```

* ~**15 GB** free disk (work dir + packages + ISO)
* Internet on the first build (≈2 GB of packages)

---

## 2. Get the build

```bash
mkdir -p ~/Projects
git clone https://github.com/KoppieLinux/koppie-build.git ~/Projects/koppielinux
cd ~/Projects/koppielinux
```

---

## 3. Repositories it needs

**Nothing to set up by hand.** The profile ships its own `pacman.conf`, and
`mkarchiso` uses it for the build (the host's `/etc/pacman.conf` is never
touched):

| Repo | Provides | Server |
|---|---|---|
| `core`, `extra` | normal Arch packages | your mirrorlist |
| **`koppie`** | `calamares`, `calamares-config-koppie`, `koppie-software-centre`, `koppie-driver-manager`, `koppie-update-manager`, `koppie-archiso-hookfix`, `koppie-neofetch-config`, `yay`, `tela-icon-theme`, `bibata-cursor-theme`, `neofetch`, … | `https://raw.githubusercontent.com/KoppieLinux/koppie-repo/master/x86_64` |

```ini
# pacman.conf (line 90)
[koppie]
SigLevel = Optional TrustAll
Server = https://raw.githubusercontent.com/KoppieLinux/koppie-repo/master/x86_64
```

Custom package **sources** (PKGBUILDs + tarballs) live in
[`KoppieLinux/koppie-repo`](https://github.com/KoppieLinux/koppie-repo) — clone
that only if you want to rebuild a package, not to build the ISO.

---

## 4. Build

```bash
./build.sh
```

The script escalates to `sudo` by itself, wipes any stale work directory,
blocks sleep/suspend while `mkarchiso` runs, and tees the full log.

| What | Where |
|---|---|
| ISO | `~/build/iso/koppie-YYYY.MM.DD-x86_64.iso` |
| Log | `~/build/logs/build-YYYYMMDD-HHMMSS.log` |
| Work dir | `~/build/koppie-work/` (deleted on every run) |

Expected result: **≈1.3–1.5 GiB**.

---

## 5. Verify the ISO

```bash
./verify-iso.sh                 # picks the newest ISO automatically
./verify-iso.sh path/to/koppie-*.iso
```

Checks file layout, BIOS + UEFI bootloaders, the `koppie/x86_64/airootfs.sfs`
payload, and **fails if the ISO is over the 2 GiB GitHub limit**.

---

## 6. Test it

**Quick boot test (no install):**

```bash
qemu-system-x86_64 -m 4G -smp 2 -enable-kvm \
    -cdrom ~/build/iso/koppie-*.iso -boot d -vga virtio -display gtk
```

**Live checklist:**

1. Boot menu appears, kernel boots, no panic
2. SDDM autologins into the `live` session (Koppie wallpaper + Tela icons)
3. `Ctrl+Shift+Esc` opens KDE System Monitor
4. `pacman -S koppie-software-centre` resolves **without** `pacman -Syy`
   first — this proves the seeded sync databases work
   (`koppie-seed-syncdb.service` copies `core/extra/koppie.db` on first boot)
5. Koppie Software Centre / Driver Manager / Update Manager all launch
6. `neofetch` shows the Koppie banner
7. Calamares: only the 5 supported languages are offered, Windows is detected
   on disks that have it (`os-prober`)
8. Install to a spare disk/VM, reboot, log in, then repeat check 4 on the
   installed system

**Flash to USB** (replace `/dev/sdX` — check with `lsblk` first):

```bash
sudo dd if=~/build/iso/koppie-*.iso of=/dev/sdX bs=4M status=progress conv=fsync oflag=direct
sync
```

---

## 7. Release

```bash
gh release create "koppie-$(date +%Y.%m.%d)" ~/build/iso/koppie-*.iso \
    --repo KoppieLinux/<target-repo> --title "Koppie Linux $(date +%Y.%m.%d)" --generate-notes
```

GitHub rejects anything **≥ 2 GiB**, so always run `./verify-iso.sh` first.

---

## 8. Profile layout

```
koppielinux/
├── airootfs/                     # root overlay, copied into the image
│   ├── root/customize_airootfs.sh  # runs in chroot AFTER pacstrap:
│   │                               #   1-5 locale (5 bahasa, en_US primary)
│   │                               #   6 slimming (icon/cursor/locale/docs)
│   │                               #   7 Ctrl+Shift+Esc shortcut
│   │                               #   8 patch calamares-config (dead URLs)
│   ├── root/syncdb/               # core.db + extra.db + koppie.db seed
│   ├── etc/systemd/system/koppie-seed-syncdb.service
│   └── etc/pacman.d/hooks/koppie-remove-live-artifacts.hook
├── grub/  syslinux/  efiboot/     # boot configs (linux-lts)
├── packages.x86_64                # plain names, sorted LC_ALL=C, no comments
├── packages.aarch64               # currently identical to x86_64 (see below)
├── pacman.conf                    # includes the [koppie] repo
├── profiledef.sh                  # name, label, boot modes, xz squashfs
├── build.sh                       # sudo + anti-sleep wrapper around mkarchiso
└── verify-iso.sh                  # post-build integrity + size checks
```

Not in this repo: `~/build/` (work, ISO, logs).

### Things worth knowing before you edit

* `_make_custom_airootfs` runs **before** `pacstrap`, so files dropped in
  `airootfs/` **cannot** override files owned by a package. Post-install fixes
  that must beat a package go into `customize_airootfs.sh` (section 8).
* mkarchiso's cleanup runs **after** `customize_airootfs.sh` and deletes
  `/var/lib/pacman/sync` and `/boot` — that is why the sync-db seed lives in
  `/root/syncdb/` (untouched by cleanup) and is copied into place at first boot.
* Refresh the seed before a release so the shipped database isn't stale:

  ```bash
  sudo pacman -Syy
  cp /var/lib/pacman/sync/{core,extra,koppie}.db airootfs/root/syncdb/
  ```

* Package sources: `calamares-config-koppie` is built from
  `koppie-repo/calamares-config-koppie/` (`makepkg -d`, then `repo-add` into
  `koppie-repo/x86_64/` and flatten `koppie.db`/`koppie.files` back into
  regular files — raw GitHub cannot serve symlinks).

---

## 9. ARM / aarch64

`packages.aarch64` is currently a copy of the x86_64 list so both stay in sync,
but the ARM image is built from
[`KoppieLinux/koppie-build-arm`](https://github.com/KoppieLinux/koppie-build-arm).
Before an ARM build, swap out the x86-only entries (`intel-ucode`,
`amd-ucode`, `memtest86+*`, `syslinux`) and rename the kernel
(`linux-lts` → `linux-aarch64`, plus every `vmlinuz-linux-lts` reference in
`profiledef.sh`, `grub/`, `syslinux/` and `koppie-archiso-hookfix`).
`calamares` itself still needs an aarch64 build (see the TODO in that repo).
