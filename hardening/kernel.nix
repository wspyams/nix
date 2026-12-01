{ config, lib, ... }:
let
  cfg = config.hardening;
in
{
  options.hardening = {
    restrictIoUring = lib.mkEnableOption "refusing io_uring to processes without CAP_SYS_ADMIN";
    lockKernelModules = lib.mkEnableOption "refusing to load kernel modules once the system is up";
  };

  config = lib.mkMerge [
    {
      boot.kernel.sysctl = {
        "net.core.bpf_jit_harden" = 1;
        "dev.tty.ldisc_autoload" = 0;
        "kernel.dmesg_restrict" = 1;
      };

      boot.blacklistedKernelModules = [
        "af_key"
        "appletalk"
        "atm"
        "caif_socket"
        "can"
        "kcm"
        "l2tp_ip"
        "l2tp_ip6"
        "llc2"
        "mpls_router"
        "nfc"
        "phonet"
        "qrtr"
        "rxrpc"
        "sctp"
        "smc"
      ];
    }

    (lib.mkIf cfg.restrictIoUring {
      boot.kernel.sysctl."kernel.io_uring_disabled" = 1;
    })

    (lib.mkIf cfg.lockKernelModules {
      security.lockKernelModules = true;
      boot.kernelModules = [
        "btusb"
        "cdc_acm"
        "exfat"
        "hid_generic"
        "hid_playstation"
        "ip6table_filter"
        "ip6table_nat"
        "iptable_filter"
        "iptable_nat"
        "joydev"
        "macvlan"
        "nf_conntrack_netlink"
        "nft_chain_nat"
        "nft_compat"
        "ntfs3"
        "overlay"
        "snd_seq"
        "snd_usb_audio"
        "uas"
        "usb_storage"
        "usbhid"
        "uvcvideo"
        "vfat"
        "xpad"
        "xt_MASQUERADE"
        "xt_addrtype"
        "xt_conntrack"
        "xt_mark"
        "xt_multiport"
        "xt_set"
      ];
    })
  ];
}
