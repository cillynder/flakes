{ config, ... }: {
  age.secrets.tailscale_container.file = ../secrets/tailscale/container-20270316.age;
  systemd.tmpfiles.rules = [
    "h /persist/incus_volumes - - - - +C"
  ];
  networking = {
    nftables.enable = true;
    firewall = {
      filterForward = true;
      # TODO: blanket accept at the bottom for backwards-compat, look into setting this up properly for tailscale and wg and friends
      extraForwardRules = ''
        iifname "incusbr-*" ip daddr { 100.64.0.0/10 } accept
        iifname "incusbr-*" ip daddr { 10.0.0.0/8, 172.16.0.0/12, 192.168.0.0/16, 169.254.0.0/16 } drop
        iifname "incusbr-*" ip6 daddr { fc00::/7, fe80::/10 } drop
        accept
      '';
      trustedInterfaces = [ "incusbr*" ];
    };

    # bridging
    # interfaces.${config.me.mainInterface}.useDHCP = false;
    # interfaces.br0.useDHCP = true;
    # bridges.br0.interfaces = [ config.me.mainInterface ];
    # dhcpcd.extraConfig = ''
    #   interface br0
    #   metric 500
    # '';
  };
  virtualisation = {
    incus = {
      enable = true;
      ui.enable = true;
      preseed = {
        storage_pools = [
          {
            name = "btrfs-pool";
            driver = "btrfs";
            config = {
              source = "/persist/incus_volumes";
            };
          }
        ];
        profiles = [
          {
            name = "default";
            devices = {
              root = {
                path = "/";
                pool = "btrfs-pool";
                type = "disk";
              };
            };
          }
          {
            name = "container";
            devices = {
              tailscale = {
                type = "disk";
                source = config.age.secrets.tailscale_container.path;
                path = "/tailscale_auth";
                readonly = true;
                shift = true;
              };
            };
          }
        ];
      };
    };
  };
}
