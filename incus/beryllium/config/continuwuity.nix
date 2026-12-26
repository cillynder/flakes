{ name, ports, fqdns, ... }:
let
  cacheDir = "/persist/bucket_cache";
  metrics = import ../../metrics/shared.nix;
  metricsConfig = metrics.continuwuity;
in {
  host = { pkgs, ... }: {
    services.nginx.virtualHosts."${fqdns.server}" = {
      useACMEHost = "qtnet.work";
      forceSSL = true;
      http3 = true;
      quic = true;
      reuseport = true;
      extraConfig = ''
        add_header_inherit merge;
        add_header Alt-Svc 'h3=":443"; ma=86400' always;
      '';
      locations."/".extraConfig = "return 302 'https://qtnet.work';";
      locations."/.well-known/matrix".proxyPass = "http://${name}:${toString ports.continuwuity}";
      locations."/_matrix" = {
        proxyPass = "http://${name}:${toString ports.continuwuity}";
        extraConfig = ''
          client_max_body_size 500M;
        '';
      };
      locations."/_conduwuit".proxyPass = "http://${name}:${toString ports.continuwuity}";
      locations."/_continuwuity".proxyPass = "http://${name}:${toString ports.continuwuity}";
    };

    services.nginx.virtualHosts."${fqdns.name}" = {
      useACMEHost = "qtnet.work";
      forceSSL = true;
      locations."/_continuwuity".proxyPass = "http://${name}:${toString ports.continuwuity}";
      locations."/.well-known/matrix".proxyPass = "http://${name}:${toString ports.continuwuity}";
    };

    age.secrets.rclone_beryllium.file = ../../../secrets/rclone_beryllium.age;
  };

  guest = { inputs, lib, pkgs, ... }: {
    networking.dhcpcd.wait = "ipv4";
    networking.firewall.allowedTCPPorts = with ports; [ continuwuity ];
    systemd.tmpfiles.rules = [
      "d ${cacheDir} 700 - -"
      "h ${cacheDir} - - - - +C"
    ];

    environment.systemPackages = [ pkgs.rclone ];
    fileSystems."/persist/continuwuity/media_mount" = {
      device = "b2:qtnetwork-media/";
      fsType = "rclone";
      options = [
        "rw"
        "nodev"
        "_netdev"
        "nofail"
        "allow_other"
        "args2env"
        "config=/binds/rclone_beryllium"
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
        "rc_addr=:${metricsConfig.rclonePort}"
        "no_modtime"
      ];
    };

    fileSystems."/persist/continuwuity/media" = {
      device = "/persist/continuwuity/media_mount";
      fsType = "none";
      options = [
        "rbind"
        "_netdev"
        "nofail"
        "x-systemd.requires-mounts-for=/persist/continuwuity/media_mount"
      ];
    };

    fileSystems."/var/lib/continuwuity" = {
      device = "/persist/continuwuity";
      fsType = "none";
      options = [ "rbind" ];
    };

    systemd.services.continuwuity.serviceConfig.DynamicUser = lib.mkForce false;
    systemd.services.continuwuity.after = [ "persist-continuwuity-media.mount" ];
    services.matrix-continuwuity = {
      enable = true;
      package = inputs.continuwuity.packages.${pkgs.stdenv.hostPlatform.system}.default;
      extraEnvironment = {
        OTEL_EXPORTER_OTLP_ENDPOINT = "http://${metrics.hostname}:${toString metrics.ports.victraces_grpc}";
        OTEL_EXPORTER_OTLP_PROTOCOL = "grpc";
      };
      settings.global = {
        address = [ "0.0.0.0" ];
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
        rocksdb_fallocate = false;

        allow_prometheus_metrics = true;
        prometheus_metrics_token = metricsConfig.token;
        allow_otlp = true;
        well_known = {
          client = "https://${fqdns.server}";
          server = "${fqdns.server}:443";
          support_email = "qtnet@lava.moe";
          support_mxid = "@cilly:${fqdns.name}";
          support_pgp_key = "openpgp4fpr:059F098EBF0E9A13E10A46BF6500251E087653C9";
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
