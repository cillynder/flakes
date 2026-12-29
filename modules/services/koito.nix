{ config, ... }:
let
  fqdn = "listen.lava.moe";
  port = 4110;
in {
  me.binds."/var/lib/private/koito" = "koito";
  age.secrets.koito_env.file = ../../secrets/searx_env.age;

  services.nginx.virtualHosts."${fqdn}" = {
    useACMEHost = "lava.moe";
    forceSSL = true;
    locations."/".proxyPass = "http://127.0.0.1:${toString port}";
  };

  services.koito = {
    enable = true;
    environmentFile = config.age.secrets.koito_env.path;
    environment = {
      KOITO_DEFAULT_PASSWORD = "meowmeowmeow!";
      KOITO_LISTEN_PORT = port;
      KOITO_ENABLE_STRUCTURED_LOGGING = "true";
      KOITO_MUSICBRAINZ_URL = "https://mbm.lava.moe";
      KOITO_MUSICBRAINZ_RATE_LIMIT = "50";
      KOITO_ENABLE_LBZ_RELAY = "true";
      KOITO_LBZ_RELAY_URL = "https://api.listenbrainz.org/1";
    };
  };
}
