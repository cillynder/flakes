{ ... }:
let
  conf = import ../metrics/shared.nix;
  host = conf.hostname;
  port = conf.ports.viclogs;
in {
  services.vlagent = {
    enable = true;
    remoteWrite.url = "http://${host}:${toString port}/insert/native";
  };

  systemd.services."systemd-journal-upload".after = [ "vlagent.service" ];
  systemd.services."systemd-journal-upload".bindsTo = [ "vlagent.service" ];
  services.journald.settings.Journal = {
    SystemMaxUse = "500M";
    MaxRetentionSec = "7day";
  };
  services.journald.upload = {
    enable = true;
    settings.Upload.URL = "http://127.0.0.1:9429/insert/journald";
  };
}
