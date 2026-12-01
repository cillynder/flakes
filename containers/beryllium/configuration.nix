{ config, inputs, pkgs, fqdns, ports, ... }:
let
  keyFile = "/run/livekit.key";
in {
  system.stateVersion = "25.11";
  fileSystems."/var/lib/private" = {
    device = "/persist";
    fsType = "none";
    options = [ "bind" ];
  };
  fileSystems."${config.services.mautrix-discord.dataDir}" = {
    device = "/persist/mautrix-discord";
    fsType = "none";
    options = [ "bind" ];
  };
  networking.firewall.allowedTCPPorts = with ports; [ continuwuity livekitRtc livekitJwt livekit mautrixDiscord ];
  networking.firewall.allowedUDPPortRanges = with ports; [ { from = livekitStart; to = livekitEnd; } ];
  # TODO: this should be generically set
  networking.useHostResolvConf = false;
  # TODO: link this with outer container's address
  networking.nameservers = [ "10.30.2.1" ];

  services.matrix-continuwuity = {
    enable = true;
    package = inputs.continuwuity.packages.${pkgs.stdenv.hostPlatform.system}.default;
    settings.global = {
      # TODO: link this with outer container's address
      address = [ "10.30.2.2" ];
      port = [ ports.continuwuity ];
      max_request_size = 500 * 1024 * 1024;
      server_name = fqdns.name;
      allow_registration = true;
      allow_outgoing_presence = true;
      allow_sticky_events = true;
      auto_join_rooms = [ "#announce:${fqdns.name}" ];
      url_preview_domain_explicit_allowlist = [ "*" ];
      url_preview_allow_audio_video = true;
      federation_timeout = 180;

      well_known = {
        client = "https://${fqdns.server}";
        server = "${fqdns.server}:443";
        support_email = "qtnet@lava.moe";
        support_mxid = "@cilly:${fqdns.name}";
        support_pgp_key = "openpgp4fpr:059F098EBF0E9A13E10A46BF6500251E087653C9";
      };

      matrix_rtc = {
        foci = [{
          type = "livekit";
          livekit_service_url = "https://${fqdns.livekit}";
        }];
      };

      experiments = {
        msc3814 = true;  # MSC3814: Dehydrated devices with SSSS
        msc4155 = false; # MSC4155: Invite filtering | no sable support yet
        msc4174 = true;  # MSC4174: Web push
        msc4406 = false; # MSC4406: `M_SENDER_IGNORED` error code | no sable support yet
        msc4484 = false; # MSC4484: Server Administration OAuth Scope
        msc4494 = false; # MSC4494: Membership-based invite blocking | no sable support yet
        msc4495 = true;  # MSC4495: Selective Presence
        msc4556 = true;  # MSC4556: Notary request limits
        msc4560 = true;  # MSC4560: Stripped state requests over federation
      };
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

  # mautrix-discord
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
}
