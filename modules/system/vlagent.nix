{ ... }:
let
  conf = import ../../incus/metrics/shared.nix;
  host = conf.hostname;
  port = conf.ports.viclogs;
in {
  services.vlagent = {
    enable = true;
    remoteWrite.url = "http://${host}:${toString port}/insert/native";
    extraArgs = [
      "-tmpDataPath=/var/cache/vlagent/tmp"
    ];
  };

  services.journald.upload = {
    enable = true;
    settings.Upload.URL = "http://127.0.0.1:9429/insert/journald";
  };

  services.journald.settings.Journal = {
    SystemMaxUse = "500M";
    MaxRetentionSec = "7day";
  };
}
