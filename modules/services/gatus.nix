{ pkgs, ... }:
let
  fqdn = "status.lava.moe";
  port = 39847;

  jsonFormat = pkgs.formats.json {};
in {
  services.nginx.virtualHosts."${fqdn}" = {
    useACMEHost = "lava.moe";
    forceSSL = true;
    locations."/".proxyPass = "http://[::1]:${toString port}";
  };
  services.gatus = {
    enable = true;
    settingsFile = jsonFormat.generate "config.yaml" {
      storage = {
        type = "sqlite";
        path = "data.db";
      };
      web.port = port;
      endpoints = [
        {
          name = "matrix (beryllium)";
          url = "https://beryllium.qtnet.work/_matrix/federation/v1/version";
          extra-labels = [ "public" ];
          conditions = [
            "[STATUS] == 200"
            "has([BODY].server)"
          ];
        }
        {
          name = "forgejo (citrine)";
          url = "https://lab.lava.moe/api/healthz";
          extra-labels = [ "public" ];
          conditions = [
            "[STATUS] == 200"
            "[BODY].status == pass"
          ];
        }
        {
          name = "immich-proxy";
          url = "https://memo.lava.moe/share/healthcheck";
          extra-labels = [ "public" ];
          conditions = [
            "[STATUS] == 200"
            "[BODY] == ok"
          ];
        }
        {
          name = "niks3";
          url = "https://store.lava.moe/api/cache-stats";
          extra-labels = [ "public" ];
          conditions = [
            "[STATUS] == 200"
            "has([BODY].objects)"
          ];
        }
        {
          name = "searxng";
          url = "https://search.lava.moe/healthz";
          extra-labels = [ "public" ];
          conditions = [
            "[STATUS] == 200"
            "[BODY] == OK"
          ];
        }

        {
          name = "pastel";
          url = "https://cilly.moe";
          extra-labels = [ "public" "website" ];
          conditions = [
            "[STATUS] == 200"
          ];
        }
        {
          name = "pastel-alt";
          url = "https://cilly.dev";
          extra-labels = [ "public" "website" ];
          conditions = [
            "[STATUS] == 200"
          ];
        }
        {
          name = "lava";
          url = "https://lava.moe";
          extra-labels = [ "public" "website" ];
          conditions = [
            "[STATUS] == 200"
          ];
        }

        {
          name = "vaultwarden (diamond)";
          url = "https://astransia.lava.moe/api/alive";
          extra-labels = [ "local" ];
          conditions = [
            "[STATUS] == 200"
            "len([BODY]) > 0"
          ];
        }

        {
          name = "home-assistant (meadow)";
          url = "https://home.lava.moe/manifest.json";
          extra-labels = [ "local" "home" ];
          conditions = [
            "[STATUS] == 200"
            "has([BODY].name)"
          ];
        }
        {
          name = "immich";
          url = "https://photos.lava.moe/api/server/ping";
          extra-labels = [ "local" "home" ];
          conditions = [
            "[STATUS] == 200"
            "[BODY].res == pong"
          ];
        }
        {
          name = "navidrome (emerald)";
          url = "https://navia.lava.moe/ping";
          extra-labels = [ "local" "home" ];
          conditions = [
            "[STATUS] == 200"
            "[BODY].res == ."
          ];
        }
        {
          name = "opencloud (garnet)";
          url = "https://cloud.lava.moe/healthz";
          extra-labels = [ "local" "home" ];
          conditions = [
            "[STATUS] == 200"
            "[BODY].res == OK"
          ];
        }
      ];
    }
    ;
  };
}
