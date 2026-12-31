# LACP (802.3ad) uplink bond for cluster nodes cabled to the managed switch
# (solair, Cisco Catalyst 3850): combines two 1G ports (eno1 + eno2) into
# bond0 for 2 Gbps aggregate LAN/WAN throughput and ~3s cable failover.
#
# systemd-networkd owns bond0 and its slave ports (alongside mesh0 in
# mesh.nix); NetworkManager is told to leave them alone.
#
#   ynix.uplinkBond = {
#     ports = ["eno1" "eno2"];
#   };
{...}: {
  flake.nixosModules.uplink-bond = {
    config,
    lib,
    ...
  }: let
    cfg = config.ynix.uplinkBond;
  in {
    options.ynix.uplinkBond = with lib; {
      interface = mkOption {
        type = types.str;
        default = "bond0";
        description = "Name of the LACP bond interface.";
      };
      ports = mkOption {
        type = types.listOf types.str;
        default = ["eno1" "eno2"];
        description = "Physical interfaces enslaved into the LACP bond.";
      };
      dns = mkOption {
        type = types.listOf types.str;
        default = ["192.168.1.1" "1.1.1.1" "9.9.9.9"];
        description = "Nameservers for resolvconf (mesh.nix disables systemd-resolved, so networkd DHCP cannot populate /etc/resolv.conf).";
      };
    };

    config = {
      boot.kernelModules = ["bonding"];

      # systemd-networkd owns both the LACP uplink (bond0) and the 25G mesh
      # (mesh0) on these headless servers. Disabling NetworkManager avoids
      # fighting over eno1/eno2 (and RKE2's rke2-canal.conf overwriting
      # `[keyfile] unmanaged-devices=`).
      networking.networkmanager.enable = lib.mkForce false;
      networking.useDHCP = lib.mkForce false;

      # mesh.nix disables systemd-resolved, so systemd-networkd's DHCP cannot
      # feed /etc/resolv.conf; configure resolvconf explicitly instead.
      networking.nameservers = cfg.dns;

      systemd.network = {
        enable = true;

        netdevs."10-${cfg.interface}" = {
          netdevConfig = {
            Kind = "bond";
            Name = cfg.interface;
          };
          bondConfig = {
            Mode = "802.3ad";
            TransmitHashPolicy = "layer3+4";
            MIIMonitorSec = "100ms";
            # Matches `lacp rate fast` on the Cisco 3850 (~3s failover).
            LACPTransmitRate = "fast";
          };
        };

        networks."10-${cfg.interface}-ports" = {
          matchConfig.Name = cfg.ports;
          networkConfig.Bond = cfg.interface;
          linkConfig.RequiredForOnline = "no";
        };

        networks."20-${cfg.interface}" = {
          matchConfig.Name = cfg.interface;
          networkConfig = {
            DHCP = "ipv4";
            LinkLocalAddressing = "ipv6";
          };
          dhcpV4Config = {
            UseDNS = false;
            UseDomains = false;
          };
          linkConfig.RequiredForOnline = "no";
        };
      };
    };
  };
}
