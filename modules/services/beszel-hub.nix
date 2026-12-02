{ config, ... }: let
  fqdn = "health.lava.moe";
  port = 8090;
in {
  age.secrets."beszel_ed25519" = {
    file = ../../secrets/beszel_ed25519.age;
    owner = "beszel-hub";
    group = "beszel-hub";
    mode = "400";
  };

  systemd.tmpfiles.rules = [
    "L+ ${config.services.beszel.hub.dataDir}/beszel_data/id_ed25519 - - - - ${config.age.secrets."beszel_ed25519".path}"
    "L+ ${config.services.beszel.hub.dataDir}/beszel_data/id_ed25519.pub - - - - ${../../res/beszel_ed25519.pub}"
  ];

  services.nginx.virtualHosts."${fqdn}" = {
    useACMEHost = "lava.moe";
    forceSSL = true;
    locations."/".proxyPass = "http://127.0.0.1:${toString port}";
  };

  services.beszel.hub = {
    enable = true;
    host = "127.0.0.1";
    port = port;
    environment = {
      APP_URL = "https://${fqdn}";
      # TODO: hook up with uptime kuma
      # HEARTBEAT_URL = "";
    };
  };
}
