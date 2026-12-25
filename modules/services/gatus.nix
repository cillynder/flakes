{ lib, pkgs, ... }:
let
  fqdn = "status.lava.moe";
  port = 39847;

  metricsConfig = import ../../incus/metrics/shared.nix;
  metricsUrl = lib.mapAttrs (name: value: "http://${metricsConfig.hostname}:${toString value}/health") metricsConfig.ports;

  jsonFormat = pkgs.formats.json {};
in {
  services.nginx.virtualHosts."${fqdn}" = {
    useACMEHost = "lava.moe";
    forceSSL = true;
    locations."/".proxyPass = "http://[::1]:${toString port}";
  };
  services.gatus = {
    enable = true;
    configFile = jsonFormat.generate "config.yaml" {
      storage = {
        type = "sqlite";
        path = "/var/lib/gatus/data.db";
      };
      web.port = port;
      endpoints = [
        {
          name = "forgejo (citrine)";
          url = "https://lab.lava.moe/api/healthz";
          group = "public";
          # extra-labels = [ "public" ];
          conditions = [
            "[STATUS] == 200"
            "[BODY].status == pass"
          ];
        }
        {
          name = "immich-proxy";
          url = "https://memo.lava.moe/share/healthcheck";
          group = "public";
          # extra-labels = [ "public" ];
          conditions = [
            "[STATUS] == 200"
            "[BODY] == ok"
          ];
        }
        {
          name = "niks3";
          url = "https://store.lava.moe/api/cache-stats";
          group = "public";
          # extra-labels = [ "public" ];
          conditions = [
            "[STATUS] == 200"
            "has([BODY].objects) == true"
          ];
        }
        {
          name = "searxng";
          url = "https://search.lava.moe/healthz";
          group = "public";
          # extra-labels = [ "public" ];
          conditions = [
            "[STATUS] == 200"
            "[BODY] == OK"
          ];
        }

        {
          name = "continuwuity";
          url = "https://beryllium.qtnet.work/_matrix/federation/v1/version";
          group = "public:matrix (beryllium)";
          # TODO: https://github.com/TwiN/gatus/pull/1924
          # extra-labels = [ "public" ];
          conditions = [
            "[STATUS] == 200"
            "has([BODY].server) == true"
          ];
        }
        {
          name = "livekit";
          url = "https://livekit.qtnet.work";
          group = "public:matrix (beryllium)";
          conditions = [
            "[STATUS] == 200"
            "[BODY] == OK"
          ];
        }
        {
          name = "mautrix-discord";
          url = "https://md-proxy.qtnet.work/_matrix/mau/ready";
          group = "public:matrix (beryllium)";
          conditions = [
            "[STATUS] == 200"
            "[BODY] == {}"
          ];
        }

        {
          name = "grafana";
          url = "https://metrics.qtnet.work/api/health";
          group = "local:metrics (iodite)";
          conditions = [
            "[STATUS] == 200"
            "[BODY].database == ok"
          ];
        }
        {
          name = "victoriametrics";
          url = metricsUrl.vicmetrics;
          group = "local:metrics (iodite)";
          conditions = [
            "[STATUS] == 200"
            "[BODY] == OK"
          ];
        }
        {
          name = "victorialogs";
          url = metricsUrl.viclogs;
          group = "local:metrics (iodite)";
          conditions = [
            "[STATUS] == 200"
            "[BODY] == OK"
          ];
        }
        {
          name = "victoriatraces";
          url = metricsUrl.victraces;
          group = "local:metrics (iodite)";
          conditions = [
            "[STATUS] == 200"
            "[BODY] == OK"
          ];
        }

        {
          name = "pastel";
          url = "https://cilly.moe";
          group = "public:website";
          # extra-labels = [ "public" "website" ];
          conditions = [
            "[STATUS] == 200"
          ];
        }
        {
          name = "pastel-alt";
          url = "https://cilly.dev";
          group = "public:website";
          # extra-labels = [ "public" "website" ];
          conditions = [
            "[STATUS] == 200"
          ];
        }
        {
          name = "lava";
          url = "https://lava.moe";
          group = "public:website";
          # extra-labels = [ "public" "website" ];
          conditions = [
            "[STATUS] == 200"
          ];
        }

        {
          name = "vaultwarden (diamond)";
          url = "https://astransia.lava.moe/api/alive";
          group = "local";
          # extra-labels = [ "local" ];
          conditions = [
            "[STATUS] == 200"
            "len([BODY]) > 0"
          ];
        }

        {
          name = "transmission (amethyst)";
          url = "https://amethyst.lava.moe/transmission/web/";
          group = "local:home";
          # extra-labels = [ "local" "home" ];
          conditions = [
            "[STATUS] == 200"
            "len([BODY]) > 0"
          ];
        }
        {
          name = "home-assistant (meadow)";
          url = "https://home.lava.moe/manifest.json";
          group = "local:home";
          # extra-labels = [ "local" "home" ];
          conditions = [
            "[STATUS] == 200"
            "has([BODY].name) == true"
          ];
        }
        {
          name = "immich";
          url = "https://photos.lava.moe/api/server/ping";
          group = "local:home";
          # extra-labels = [ "local" "home" ];
          conditions = [
            "[STATUS] == 200"
            "[BODY].res == pong"
          ];
        }
        {
          name = "navidrome (emerald)";
          url = "https://navia.lava.moe/ping";
          group = "local:home";
          # extra-labels = [ "local" "home" ];
          conditions = [
            "[STATUS] == 200"
            "[BODY] == ."
          ];
        }
        {
          name = "opencloud (garnet)";
          url = "https://cloud.lava.moe/healthz";
          group = "local:home";
          # extra-labels = [ "local" "home" ];
          conditions = [
            "[STATUS] == 200"
            "[BODY] == OK"
          ];
        }

        {
          name = "alyssum";
          url = "icmp://alyssum";
          group = "ping";
          conditions = [
            "[CONNECTED] == true"
          ];
        }
        {
          name = "beryllium";
          url = "icmp://beryllium";
          group = "ping";
          conditions = [
            "[CONNECTED] == true"
          ];
        }
        {
          name = "iodite";
          url = "icmp://iodite";
          group = "ping";
          conditions = [
            "[CONNECTED] == true"
          ];
        }
      ];
    }
    ;
  };
}
