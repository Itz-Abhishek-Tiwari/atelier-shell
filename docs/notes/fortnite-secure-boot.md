# Fortnite (EAC Linux v2) on this Arch laptop: plan

This setup adds a second, locked-down boot used only for Fortnite. Your everyday
boot (rEFInd → `linux-zen` UKI, NVIDIA DKMS, all your modules) keeps working as it does now.

Machine as checked on 2026-12-13: Lenovo 82EY, Ryzen 5 4600H + GTX 1650 Mobile
(Turing, so `nvidia-open` works), INSYDE UEFI already in **Setup Mode**, TPM 2.0 present,
AMD-Vi IOMMU on, ESP = `/boot` (599 MB free), rEFInd at `\EFI\refind\refind_x64.efi`.

## How it fits together

```
Firmware (Secure Boot ON: your sbctl key + Microsoft + CachyOS EAC CA in db)
├── rEFInd (signed by you) ── linux-zen UKI (signed by you)     ← daily, unchanged
└── "CachyOS EAC" entry ── systemd-boot (signed by CachyOS)
                           └── linux-cachyos-eac + signed nvidia-open modules
                               lockdown=integrity, sig_enforce, no kexec   ← Fortnite
```

The anti-cheat only accepts a boot that the **CachyOS EAC CA** verified. If you sign
your own kernel with your own key, it won't pass, and neither will your DKMS NVIDIA module.
That is why the Fortnite boot uses CachyOS's pre-signed kernel and modules.

> ⚠️ Plain Arch is not a documented target of CachyOS's EAC guide. Everything you need
> is in the generic `[cachyos]` repo, but you're mixing distros, so expect the odd
> `pacman -Syu` that has to wait a day for CachyOS to catch up (see "Upkeep").

---

## 0. Before you start

- Charge the laptop and update fully: `sudo pacman -Syu`, then reboot.
- Know your way back: F2 at the Lenovo logo opens firmware setup, where you can turn
  Secure Boot off again. Disabling Secure Boot does not lose any data.
- Keep a live Arch USB nearby. With Secure Boot on, it only boots if Microsoft keys are
  enrolled (they will be), or you can turn Secure Boot off first.

## 1. Add the CachyOS repo (generic x86-64 only, no v3/v4)

Don't use CachyOS's `cachyos-repo.sh`. Your CPU supports x86-64-v4, so that script would
add the v3/v4 repos and swap most of your system for CachyOS builds.

```bash
sudo pacman-key --recv-keys F3B607488DB35A47 --keyserver keyserver.ubuntu.com
sudo pacman-key --lsign-key F3B607488DB35A47
sudo pacman -U https://mirror.cachyos.org/repo/x86_64/cachyos/cachyos-keyring-20240331-1-any.pkg.tar.zst \
               https://mirror.cachyos.org/repo/x86_64/cachyos/cachyos-mirrorlist-27-1-any.pkg.tar.zst
```

Add this to `/etc/pacman.conf` **above `[core]`**:

```ini
[cachyos]
Include = /etc/pacman.d/cachyos-mirrorlist
```

Why above `[core]`: `linux-cachyos-eac-nvidia-open` needs exactly CachyOS's
`nvidia-utils` (620.85.02 today, while Arch has 620.73.04). With `[cachyos]` first,
the NVIDIA userspace, the DKMS driver and the EAC modules stay in step. The cost is that
about 50 packages you have installed switch to CachyOS's generic builds (mesa, pacman,
linux-firmware, nvidia-*, dkms, yay, …). Those are ordinary x86-64 builds.

```bash
sudo pacman -Syyuu     # the double u lets pacman switch packages to the [cachyos] versions
```

Reboot once and check that the desktop, NVIDIA offload and games still work on `linux-zen`.

## 2. Install the EAC pieces

Install only these packages. Skip `linux-cachyos-eac-headers`, and skip `cachyos-settings`
unless you want `eac-status` (it also pulls in ananicy-cpp and CachyOS sysctl tweaks that
would compete with Atelier's own performance modes).

```bash
sudo pacman -S sbctl cachyos-eac-signing-key linux-cachyos-eac linux-cachyos-eac-nvidia-open systemd-boot-cachyos-signed
```

The EAC kernel already has `v4l2loopback`, `ntsync` and `wireguard` built in, so those
work in the Fortnite boot too.

mkinitcpio creates a `linux-cachyos-eac.preset`. Leave it as a **plain image, not a
UKI**: the EAC boot needs `/boot/vmlinuz-linux-cachyos-eac` and
`/boot/initramfs-linux-cachyos-eac.img`. Check that both files exist:

```bash
ls -la /boot/vmlinuz-linux-cachyos-eac /boot/initramfs-linux-cachyos-eac.img
```

## 3. Create and enroll the Secure Boot keys

The firmware is already in Setup Mode, so you can enroll everything in one go:
your own key, Microsoft's keys (required for the GTX 1650's option ROM; leaving them out
can leave you with a black screen at boot) and the CachyOS EAC CA.

```bash
sudo sbctl status                # Setup Mode: Enabled
sudo sbctl create-keys
sudo sbctl enroll-keys --microsoft --firmware-builtin --custom
# if it says "could not enroll built-in firmware keys":
#   sudo sbctl enroll-keys --microsoft --custom
sudo sbctl list-enrolled-keys    # db must list "CachyOS EAC CA"
```

## 4. Sign your everyday boot chain with your own key

```bash
sudo sbctl sign -s /boot/EFI/refind/refind_x64.efi
sudo sbctl sign -s /boot/EFI/Linux/arch-linux-zen.efi
sudo find /boot -maxdepth 1 -name 'vmlinuz-*' ! -name vmlinuz-linux-cachyos-eac -exec sbctl sign -s {} \;
sudo sbctl verify                # sign whatever else it lists, e.g. refind/drivers_x64/*.efi, arch-linux.efi
```

**Never** sign `vmlinuz-linux-cachyos-eac` or the CachyOS systemd-boot yourself. A
second signature makes the check fail. If `sbctl list-files` shows either of them, run
`sudo sbctl remove-file <path>`.

## 5. Set up the EAC boot entry (signed systemd-boot, alongside rEFInd)

```bash
ESP=/boot
sudo install -Dm644 /usr/lib/systemd/boot/efi/systemd-bootx64.efi.signed "$ESP/EFI/cachyos-eac/systemd-bootx64.efi"
sudo sbverify --cert /usr/share/cachyos-eac/cachyos-eac-ca.crt "$ESP/EFI/cachyos-eac/systemd-bootx64.efi"
sudo sbverify --cert /usr/share/cachyos-eac/cachyos-eac-ca.crt /boot/vmlinuz-linux-cachyos-eac
```

Create `/boot/loader/entries/cachyos-eac.conf`. Its `options` line is your current
cmdline plus the EAC flags (`intel_iommu=on` does nothing on AMD and is kept so the check matches):

```
title   CachyOS (EAC)
linux   /vmlinuz-linux-cachyos-eac
initrd  /initramfs-linux-cachyos-eac.img
options root=PARTUUID=50661d20-c2f0-4408-9309-2866c76401f4 rootflags=subvol=@ rw rootfstype=btrfs zswap.enabled=0 quiet loglevel=3 rd.udev.log_level=3 systemd.show_status=auto video=HDMI-A-1:e lockdown=integrity lsm=landlock,lockdown,yama,integrity,bpf iommu.passthrough=0 intel_iommu=on module.sig_enforce=1 sysctl.kernel.kexec_load_disabled=1
```

Create `/boot/loader/loader.conf` (rEFInd ignores this file):

```
default cachyos-eac.conf
timeout 0
```

Add the firmware entry without making it the default, so rEFInd stays first:

```bash
sudo efibootmgr --create-only --disk /dev/nvme0n1 --part 1 --label "CachyOS EAC" --loader '\EFI\cachyos-eac\systemd-bootx64.efi'
```

Stop rEFInd from listing the EAC kernel directly, because booting it from rEFInd fails the check:

```bash
printf 'dont_scan_files +,vmlinuz-linux-cachyos-eac\ndont_scan_dirs +,EFI/cachyos-eac\n' | sudo tee -a /boot/EFI/refind/refind.conf
```

## 6. Turn Secure Boot on

```bash
systemctl reboot --firmware-setup
```

In the Lenovo firmware: Security → Secure Boot → **Enabled**. Don't choose "Reset to
Setup Mode" or "Restore Factory Keys". Then Save & Exit. You should land in rEFInd →
linux-zen as usual. Check:

```bash
sudo sbctl status      # Secure Boot: Enabled
```

Also confirm the NVIDIA DKMS module still loads on linux-zen (`nvidia-smi`). Arch's
kernel doesn't enforce module signatures, so it should.

## 7. Boot into Fortnite mode

```bash
EAC=$(efibootmgr | sed -n 's/^Boot\([0-9A-F]\{4\}\)\* CachyOS EAC.*/\1/p')
sudo efibootmgr --bootnext "$EAC" && systemctl reboot
```

This boots the EAC entry once. The next normal reboot goes back to rEFInd. Inside the EAC boot:

```bash
cat /sys/kernel/security/lockdown        # [integrity]
cat /proc/sys/kernel/kexec_load_disabled # 1
nvidia-smi                               # signed nvidia-open module loaded
cat /proc/sys/kernel/tainted             # ideally 0
```

(`sudo eac-status` gives the full checklist, if you installed `cachyos-settings`.)

Then launch Fortnite and see whether the anti-cheat accepts the system.

## Upkeep

- `pacman -Syu` keeps the EAC kernel, its NVIDIA modules and the CachyOS systemd-boot
  current. The `EFI/cachyos-eac` copy updates itself while that folder exists.
- `systemd-boot-cachyos-signed` pins an exact `systemd` version. When Arch ships a newer
  systemd before CachyOS rebuilds, `-Syu` refuses to run. Wait a day and try again.
- sbctl's pacman/mkinitcpio hooks re-sign your own files (zen UKI, rEFInd) on updates.
  Run `sudo sbctl verify` after a `refind-install`.

## Undo

1. Turn Secure Boot off in the firmware (F2).
2. `sudo efibootmgr -b <EAC num> -B`, then `sudo rm -r /boot/EFI/cachyos-eac /boot/loader`.
3. `sudo pacman -Rns linux-cachyos-eac linux-cachyos-eac-nvidia-open systemd-boot-cachyos-signed cachyos-eac-signing-key`
4. Remove `[cachyos]` from pacman.conf, then `sudo pacman -Syyuu` to go back to Arch's builds.
