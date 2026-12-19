shared: { ... }: {
  age.secrets.grafana_key.file = ../../secrets/grafana_key.age;
  age.secrets.mautrix_discord_env.file = ../../secrets/mautrix_discord_env.age;

  systemd.tmpfiles.rules = [ "d /persist/containers/beryllium 755 root users" ];

  services.nginx.virtualHosts."${shared.fqdns.grafana}" = {
    useACMEHost = "qtnet.work";
    forceSSL = true;

    locations."/" = {
      proxyPass = "http://${shared.hostname}:${toString shared.ports.grafana}";
      proxyWebsockets = true;
    };
  };
}
