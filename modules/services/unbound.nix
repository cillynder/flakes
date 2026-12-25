{ inputs, config, lib, pkgs, gcSecrets, ... }:
let
  dir = "/persist/unbound";

  converted = pkgs.runCommand "stevenblack-hosts-unbound" {} ''
    echo "server:" > "$out"
    grep '^0\.0\.0\.0' "${inputs.stevenblack-hosts}/hosts" | awk '{print "local-zone: \""$2"\" always_refuse"}' | tail -n +2 >> "$out"
  '';
in {
  networking.firewall.interfaces = lib.mkMerge [
    { wg0 = {
      allowedUDPPorts = [ 53 853 ];
      allowedTCPPorts = [ 53 853 ];
    }; }
    (lib.mkIf (!config.networking.nftables.enable) {
      "ve-+" = {
        allowedUDPPorts = [ 53 853 ];
        allowedTCPPorts = [ 53 853 ];
      };
    })
    (lib.mkIf (config.networking.nftables.enable) {
      "ve-*" = {
        allowedUDPPorts = [ 53 853 ];
        allowedTCPPorts = [ 53 853 ];
      };
    })
  ];
  systemd.tmpfiles.rules = [ "d ${dir} 700 unbound unbound" ];

  services.unbound = {
    enable = true;
    stateDir = dir;
    settings = {
      forward-zone = [
        {
          name = ".";
          forward-tls-upstream = true;
          forward-addr = [
            "2606:4700:4700::1111@853#cloudflare-dns.com"
            "2606:4700:4700::1001@853#cloudflare-dns.com"
            "2001:4860:4860::8888@853#dns.google"
            "2001:4860:4860::8844@853#dns.google"
            "1.1.1.1@853#cloudflare-dns.com"
            "1.0.0.1@853#cloudflare-dns.com"
            "8.8.8.8@853#dns.google"
            "8.8.4.4@853#dns.google"
          ];
        }
        {
          name = "ts.net.";
          forward-addr = [ "100.100.100.100" ];
          forward-no-cache = true;
        }
      ];

      remote-control = {
        control-enable = true;
      };

      server = {
        # TODO: fix this
        interface = [ "127.0.0.1" "::1" "tailscale0" "wg0" "ve-citrine" "ve-diamond" ];
        access-control = [
          "127.0.0.1/8      allow"
          "10.0.0.0/8       allow"
          "100.64.0.0/10    allow"
          "192.168.100.0/24 allow"
          "fd0d::/16        allow"
          "fd7a:115c:a1e0::/48 allow"
          "${gcSecrets.wireguard.ipv6Subnet}:/80 allow"
        ];
        domain-insecure = [ "\"local.lava.moe\"" "\"ts.net.\"" ];
        extended-statistics = true;
        local-zone = [ "\"warden.local.lava.moe.\" redirect" ];
        local-data = [
          "\"warden.local.lava.moe. IN A 10.100.0.2\""
        ];
      };

      include = "${converted}";
    };
  };

  systemd.services.unbound.serviceConfig.ReadWritePaths = [ dir ];

  services.prometheus.exporters.unbound = {
    enable = config.services.vmagent.enable;
    unbound = {
      ca = "${dir}/unbound_server.pem";
      certificate = "${dir}/unbound_control.pem";
      key = "${dir}/unbound_control.key";
    };
  };
  services.vmagent.prometheusConfig.scrape_configs = [
    {
      job_name = "unbound";
      scheme = "http";
      metrics_path = "/metrics";
      static_configs = [{
        targets = [ "http://localhost:${toString config.services.prometheus.exporters.unbound.port}" ];
      }];
    }
  ];
}
