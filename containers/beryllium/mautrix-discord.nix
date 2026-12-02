{ fqdns, ips, ports, ... }: {
  host = { ... }: {
    services.nginx.virtualHosts."${fqdns.mautrixProxy}" = {
      useACMEHost = "qtnet.work";
      forceSSL = true;
      locations."/" = {
        proxyPass = "http://${ips.client4}:${toString ports.mautrixDiscord}";
        proxyWebsockets = true;
      };
    };
  };

  guest = { config, ... }: {
    networking.firewall.allowedTCPPorts = [ ports.mautrixDiscord ];

    fileSystems."${config.services.mautrix-discord.dataDir}" = {
      device = "/persist/mautrix-discord";
      fsType = "none";
      options = [ "bind" ];
    };

    nixpkgs.config.permittedInsecurePackages = [
      "olm-3.2.16"
    ];
    services.mautrix-discord = {
      enable = true;
      environmentFile = "/binds/mautrix_discord_env";
      settings = {
        homeserver = {
          address = "https://${fqdns.server}";
          domain = fqdns.name;
        };
        bridge = {
          backfill.forward_limits = {
            initial = {
              dm = 1000;
              channel = 500;
              thread = 500;
            };
            missed = {
              dm = -1;
              channel = -1;
              thread = -1;
            };
          };
          direct_media = {
            enabled = true;
            server_name = fqdns.mautrixProxy;
            server_key = "$MD_DM_KEY";
          };
          permissions = {
            "${fqdns.name}" = "user";
            "@cilly:${fqdns.name}" = "admin";
          };
        };
        appservice = {
          address = "http://localhost:${toString ports.mautrixDiscord}";
          hostname = "0.0.0.0";
          port = ports.mautrixDiscord;
        };
      };
    };
    systemd.services.mautrix-discord = {
      wants = [ "network-online.target" "continuwuity.service" ];
      after = [ "network-online.target" "continuwuity.service" ];
    };
  };
}
