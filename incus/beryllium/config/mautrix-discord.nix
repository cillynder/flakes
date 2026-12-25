{ name, fqdns, ports, ... }: {
  host = { ... }: {
    services.nginx.virtualHosts."${fqdns.mautrixProxy}" = {
      useACMEHost = "qtnet.work";
      forceSSL = true;
      locations."/" = {
        proxyPass = "http://${name}:${toString ports.mautrixDiscord}";
        proxyWebsockets = true;
      };
    };
  };

  guest = { config, pkgs, ... }: {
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
      package = pkgs.mautrix-discord.overrideAttrs(o: rec {
        version = "0.7.8";

        src = pkgs.fetchFromGitHub {
          owner = "mautrix";
          repo = "discord";
          rev = "v${version}";
          hash = "sha256-Lh0nqTLLidQanael88vyI7qUTSzkiYvBOgecl7dwuwY=";
        };

        vendorHash = "sha256-X8+1BEKwIKd24MFOlWSdh4ce6MF0CY1AA7LMkWdYzu0=";
      });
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
