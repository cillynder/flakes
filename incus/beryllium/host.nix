{ config, ... }: {
  age.secrets.grafana_key.file = ../../secrets/grafana_key.age;
  age.secrets.mautrix_discord_env.file = ../../secrets/mautrix_discord_env.age;

  systemd.tmpfiles.rules = [ "d /persist/containers/beryllium 755 root users" ];

  bindMounts."persist" = {
    hostPath = "/persist/containers/beryllium";
    mountPoint = "/persist";
    isReadOnly = false;
  };

  bindMounts."grafana_key" = {
    hostPath = config.age.secrets.grafana_key.path;
    mountPoint = "/binds/grafana_key";
    isReadOnly = true;
  };

  bindMounts."mautrix_discord_env" = {
    hostPath = config.age.secrets.mautrix_discord_env.path;
    mountPoint = "/binds/mautrix_discord_env";
    isReadOnly = true;
  };
}
