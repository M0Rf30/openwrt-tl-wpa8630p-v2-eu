# OpenWrt for the TP-Link TL-WPA8630P(EU) v2.0

Current OpenWrt images for one device: the TP-Link TL-WPA8630P(EU) **v2.0** powerline access point.

OpenWrt still supports this model but stopped publishing images for it after 22.03, because the default build no longer fits its flash. This repository builds a smaller one with the official [ImageBuilder](https://openwrt.org/docs/guide-user/additional-software/imagebuilder), so the kernel and packages are OpenWrt's own binaries.

A daily job checks for a new stable OpenWrt release and publishes an image for it under [Releases](https://github.com/M0Rf30/openwrt-tl-wpa8630p-v2-eu/releases).

> [!WARNING]
> Only for hardware marked `TL-WPA8630P(EU) Ver: 2.0`. Version 2.1 and other regions have a different flash layout and **will be bricked**. Recovery means opening the device and using a flash programmer.

## What's in the image

| Included | Left out |
| --- | --- |
| LuCI and SSH | HTTPS |
| 2.4 GHz and 5 GHz Wi-Fi with WPA2 | WPA3 |
| DHCP and DNS (dnsmasq) | DHCPv6, router advertisements, PPP |
| Powerline tools, with LuCI commands and the pairing button | Firewall |
| | Package manager |

This is an access point image. **It has no firewall, so don't use it as an internet router.** Packages can't be installed on the device; change [`packages.txt`](packages.txt) and build a new image instead.

## Fixes over plain OpenWrt

- **Settings survive upgrades.** OpenWrt's image puts the marker for saved settings on a 64 KB boundary, but this flash uses 4 KB blocks, so the new system looks in the wrong place and starts from defaults. Every build is checked for this, but an upgrade with this fix has not been tried on a device yet, so keep a backup. See the [patch](patches/0001-ath79-tl-wpa8630p-v2-enable-and-fix-sysupgrade.patch).
- **5 GHz works.** Recent versions no longer provide the board file this radio needs. A [boot script](files/lib/preinit/81_ath10k_board_bin) creates it from the device's own calibration data.

## Install

Use a cable, don't cut the power, and check the file against `sha256sums` first.

### From OpenWrt

Back up, then upgrade:

```sh
ssh root@192.168.1.1 'sysupgrade -b -' > backup.tar.gz
scp -O openwrt-*-squashfs-sysupgrade.bin root@192.168.1.1:/tmp/fw.bin
ssh root@192.168.1.1 'sysupgrade /tmp/fw.bin'
```

If sysupgrade reports an image version mismatch (`image 2.0, device 1.0`), your install predates the change to 4 KB blocks. Use `sysupgrade -n -F /tmp/fw.bin`, which resets the settings, and restore them by hand.

### From the TP-Link firmware

Upload the `factory` image in the TP-Link web interface. The [OpenWrt device page](https://openwrt.org/toh/tp-link/tl-wpa8630p_v2) lists the TP-Link firmware versions this is safe from. **Check yours first:** other versions use a different flash layout, and installing from them bricks the device. The factory image from this repository has not been tested on a device.

After a clean install the device is at `192.168.1.1` with no password and Wi-Fi off.

## Build it yourself

On x86-64 Linux with the [ImageBuilder prerequisites](https://openwrt.org/docs/guide-user/additional-software/imagebuilder#prerequisites):

```sh
scripts/build.sh            # latest stable
scripts/build.sh 25.12.7    # a specific version
```

Images land in `out/`. The build fails if the image is too big, leaves less than 128 KB for settings, or would lose them on upgrade.

To release a changed image for the same OpenWrt version, increase the number in `REVISION`.

## Credits

The powerline scripts and package selection come from [jwmullally/openwrt_wpa8630pv2_patched_firmware](https://github.com/jwmullally/openwrt_wpa8630pv2_patched_firmware). Licensed under [GPL-2.0](LICENSE). Not affiliated with OpenWrt or TP-Link.
