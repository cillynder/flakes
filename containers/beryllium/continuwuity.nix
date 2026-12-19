{ name, ports, fqdns, ip, ... }: {
  host = { config, pkgs, ... }: let
    cacheDir = "/persist/bucket_cache";
  in {
    networking.firewall.interfaces."ve-${name}".allowedTCPPorts = [ ports.rcrc ];

    services.nginx.virtualHosts."${fqdns.server}" = {
      useACMEHost = "qtnet.work";
      forceSSL = true;
      http3 = true;
      quic = true;
      extraConfig = ''
        add_header_inherit merge;
        add_header Alt-Svc 'h3=":443"; ma=86400' always;
      '';
      locations."/".extraConfig = "return 302 'https://qtnet.work';";
      locations."/.well-known/matrix".proxyPass = "http://${ip.client4}:${toString ports.continuwuity}";
      locations."/_matrix" = {
        proxyPass = "http://${ip.client4}:${toString ports.continuwuity}";
        extraConfig = ''
          client_max_body_size 500M;
        '';
      };
      locations."= /_continuwuity/metrics".extraConfig = "return 403;";
      locations."/_conduwuit".proxyPass = "http://${ip.client4}:${toString ports.continuwuity}";
      locations."/_continuwuity".proxyPass = "http://${ip.client4}:${toString ports.continuwuity}";
    };

    services.nginx.virtualHosts."${fqdns.name}" = {
      useACMEHost = "qtnet.work";
      forceSSL = true;
      locations."= /_continuwuity/metrics".extraConfig = "return 403;";
      locations."/_continuwuity".proxyPass = "http://${ip.client4}:${toString ports.continuwuity}";
      locations."/.well-known/matrix".proxyPass = "http://${ip.client4}:${toString ports.continuwuity}";
    };

    environment.systemPackages = [ pkgs.rclone ];
    age.secrets.rclone_beryllium.file = ../../secrets/rclone_beryllium.age;
    systemd.tmpfiles.rules = [
      "d ${cacheDir} 700 - -"
      "h ${cacheDir} - - - - +C"
    ];

    # TODO: hardcoded?
    fileSystems."/persist/containers/beryllium/continuwuity/media_mount" = {
      device = "b2:qtnetwork-media/";
      fsType = "rclone";
      options = [
        "rw"
        "nodev"
        "_netdev"
        "nofail"
        "allow_other"
        "args2env"
        "config=${config.age.secrets.rclone_beryllium.path}"
        "attr_timeout=7d"
        "dir_cache_time=7d"
        "cache_dir=${cacheDir}"
        "vfs_cache_mode=full"
        "vfs_cache_max_age=60d"
        "vfs_cache_max_size=35G"
        "vfs_cache_min_free_space=15G"
        "vfs_read_chunk_size=8M"
        "vfs_read_chunk_streams=16"
        "vfs_read_ahead=32M"
        "vfs_write_back=1m"
        "vfs_cache_poll_interval=2h"
        "vfs_refresh"
        "cache_dir=${cacheDir}"
        "poll_interval=0"
        "rc"
        "rc_enable_metrics"
        "rc_addr=${ip.host4}:${toString ports.rcrc}"
        "no_modtime"
      ];
    };
  };

  guest = { inputs, lib, pkgs, ... }: {
    networking.firewall.allowedTCPPorts = with ports; [ continuwuity ];

    fileSystems."/persist/continuwuity/media" = {
      device = "/persist/continuwuity/media_mount";
      fsType = "none";
      options = [ "rbind" ];
    };

    fileSystems."/var/lib/continuwuity" = {
      device = "/persist/continuwuity";
      fsType = "none";
      options = [ "rbind" ];
    };

    systemd.services.continuwuity.serviceConfig.DynamicUser = lib.mkForce false;
    services.matrix-continuwuity = {
      enable = true;
      package = inputs.continuwuity.packages.${pkgs.stdenv.hostPlatform.system}.default;
      # extraEnvironment = {
      #   OTEL_EXPORTER_OTLP_ENDPOINT = "http://${ip.client4}:${toString ports.victraces_grpc}";
      #   OTEL_EXPORTER_OTLP_PROTOCOL = "grpc";
      # };
      settings.global = {
        address = ip.addresses;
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
        media_startup_check = false;
        trusted_servers = [ "continuwuity.org" "matrix.org" "kyu.re" "suicide.diy" ];
        ignore_remote_content_type_checks = [ "instellate" ];

        allow_prometheus_metrics = true;
        prometheus_metrics_token = (import ../../incus/metrics/shared.nix).continuwuity.token;
        # allow_otlp = true;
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
  };
}
