{ fqdns, ports, ip, ... }: {
  host = { ... }: {
    networking.firewall = {
      allowedTCPPorts = [ ports.livekitRtc ];
      allowedUDPPortRanges = [ { from = ports.livekitStart; to = ports.livekitEnd; } ];
    };

    networking.nat.forwardPorts = [
      {
        proto = "udp";
        sourcePort = "${toString ports.livekitStart}:${toString ports.livekitEnd}";
        destination = "${ip.client4}:${toString ports.livekitStart}-${toString ports.livekitEnd}";
      }
      {
        proto = "tcp";
        sourcePort = ports.livekitRtc;
        destination = "${ip.client4}:${toString ports.livekitRtc}";
      }
    ];

    services.nginx.virtualHosts."${fqdns.livekit}" = {
      useACMEHost = "qtnet.work";
      forceSSL = true;
      locations."~ ^/(sfu/get|healthz|get_token)" = {
        extraConfig = ''
            proxy_buffering off;
        '';
        proxyPass = "http://${ip.client4}:${toString ports.livekitJwt}";
      };
      locations."/" = {
        proxyPass = "http://${ip.client4}:${toString ports.livekit}";
        proxyWebsockets = true;
      };
    };
  };

  guest = { pkgs, ... }:
  let
    keyFile = "/run/livekit.key";
  in {
    networking.firewall.allowedTCPPorts = with ports; [ livekitRtc livekitJwt livekit ];
    networking.firewall.allowedUDPPortRanges = with ports; [ { from = livekitStart; to = livekitEnd; } ];

    services.matrix-continuwuity.settings.global = {
      matrix_rtc = {
        foci = [{
          type = "livekit";
          livekit_service_url = "https://${fqdns.livekit}";
        }];
      };
    };

    # LiveKit
    services.livekit = {
      enable = true;
      openFirewall = true;
      settings = {
        room.auto_create = false;
        port = ports.livekit;
        bind_addresses = [ "10.30.2.2" ];
        rtc = {
          tcp_port = ports.livekitRtc;
          port_range_start = ports.livekitStart;
          port_range_end = ports.livekitEnd;
          use_external_ip = true;
          enable_loopback_candidate = false;
        };
      };
      inherit keyFile;
    };
    services.lk-jwt-service = {
      enable = true;
      livekitUrl = "wss://${fqdns.livekit}";
      port = ports.livekitJwt;
      inherit keyFile;
    };
    systemd.services.lk-jwt-service.environment.LIVEKIT_FULL_ACCESS_HOMESERVERS = fqdns.name;

    # LiveKit/Keygen
    systemd.services.livekit-key = {
      before = [ "lk-jwt-service.service" "livekit.service" ];
      wantedBy = [ "multi-user.target" ];
      path = with pkgs; [ livekit coreutils gawk ];
      script = ''
        echo "Key missing, generating key"
        echo "lk-jwt-service: $(livekit-server generate-keys | tail -1 | awk '{print $3}')" > "${keyFile}"
      '';
      serviceConfig.Type = "oneshot";
      unitConfig.ConditionPathExists = "!${keyFile}";
    };
  };
}
