{ config, lib, ... }: {
  age.secrets.restic_env.file = ../../secrets/restic_env.age;
  age.secrets.restic_pass.file = ../../secrets/restic_pass.age;
  age.secrets.restic_url.file = ../../secrets/restic_url.age;

  me.binds."/dandelion/containers" = "/persist/containers";

  services.restic.backups."dandelion-containers" = {
    initialize = true;
    createWrapper = true;
    progressFps = 0.016666;

    environmentFile = config.age.secrets.restic_env.path;
    passwordFile = config.age.secrets.restic_pass.path;
    repositoryFile = config.age.secrets.restic_url.path;

    paths = ["/dandelion/containers"];
    exclude = [
      "/dandelion/containers/beryllium/continuwuity/media"
      "/dandelion/containers/beryllium/continuwuity/media_mount"
      "/dandelion/containers/fluorite/downloads"
      "/dandelion/containers/fluorite/incomplete"
      "/dandelion/containers/fluorite/slskd/downloads"
    ];
    timerConfig = {
      OnCalendar = "*-*-* *:50:00";
      Persistent = true;
    };
    pruneOpts = [
      "--host ${config.networking.hostName}"
      "--keep-last 36"
      "--keep-daily 7"
      "--keep-weekly 5"
      "--keep-monthly 12"
      "--keep-yearly 75"
    ];
  };
}
