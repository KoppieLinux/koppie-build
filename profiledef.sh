#!/usr/bin/env bash
# shellcheck disable=SC2034

iso_name="koppie"
iso_label="KOPPIE_$(date --date="@${SOURCE_DATE_EPOCH:-$(date +%s)}" +%Y%m)"
iso_publisher="Koppie Linux <https://github.com/KoppieLinux>"
iso_application="Koppie Linux Live/Install DVD"
iso_version="$(date --date="@${SOURCE_DATE_EPOCH:-$(date +%s)}" +%Y.%m.%d)"
# HARUS "koppie": menentukan path /koppie/x86_64/airootfs.sfs di dalam ISO,
# dan itu persis yang ditunggu modul unpackfs.conf milik Calamares kamu.
install_dir="koppie"
bootmodes=('bios.syslinux'
           'uefi.systemd-boot')
pacman_conf="pacman.conf"
airootfs_image_type="squashfs"
airootfs_image_tool_options=('-comp' 'xz' '-Xbcj' 'x86,arm64' '-b' '1M' '-Xdict-size' '1M')
bootstrap_tarball_compression=('zstd' '-c' '-T0' '--auto-threads=logical' '--long' '-19')
kernel_params_aarch64="clk_ignore_unused pd_ignore_unused arm64.nopauth"
file_permissions=(
  ["/etc/shadow"]="0:0:400"
  ["/root"]="0:0:750"
  ["/root/.automated_script.sh"]="0:0:755"
  ["/root/.gnupg"]="0:0:700"
  ["/usr/local/bin/choose-mirror"]="0:0:755"
  ["/usr/local/bin/Installation_guide"]="0:0:755"
  ["/usr/local/bin/livecd-sound"]="0:0:755"
  # File baru Koppie (archiso copy pakai --no-preserve=mode, jadi HARUS
  # didefinisikan di sini kalau mau mode-nya bener)
  ["/etc/skel/Desktop/calamares.desktop"]="0:0:755"
  ["/etc/skel/.config/autostart/koppie-wallpaper.desktop"]="0:0:755"
  ["/etc/sudoers.d/live"]="0:0:440"
  ["/usr/local/bin/koppie-calamares"]="0:0:755"
  ["/usr/local/bin/koppie-live-user-setup"]="0:0:755"
  ["/usr/local/bin/pacman-unlock"]="0:0:755"
)
