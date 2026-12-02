{ config, lib, pkgs, ... }: let
  fqdn = "health.lava.moe";
  port = 8090;
in {
  age.secrets."beszel_ed25519".file = ../../secrets/beszel_ed25519.age;

  services.nginx.virtualHosts."${fqdn}" = {
    useACMEHost = "lava.moe";
    forceSSL = true;
    locations."/" = {
      proxyPass = "http://127.0.0.1:${toString port}";
      proxyWebsockets = true;
    };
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

  systemd.services.beszel-hub.serviceConfig = {
    LoadCredential = [
      "id_ed25519:${config.age.secrets."beszel_ed25519".path}"
      "id_ed25519.pub:${../../res/beszel_ed25519.pub}"
    ];
    ExecStartPre = lib.mkBefore [
      ''${pkgs.coreutils}/bin/ln -sf "%d/id_ed25519" "${config.services.beszel.hub.dataDir}/beszel_data/id_ed25519"''
      ''${pkgs.coreutils}/bin/ln -sf "%d/id_ed25519.pub" "${config.services.beszel.hub.dataDir}/beszel_data/id_ed25519.pub"''
    ];
  };
}
