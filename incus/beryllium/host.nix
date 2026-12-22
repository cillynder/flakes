{ config, ... }: {
  age.secrets.mautrix_discord_env.file = ../../secrets/mautrix_discord_env.age;

  systemd.tmpfiles.rules = [ "d /persist/containers/beryllium_staging 755 root users" ];
}
