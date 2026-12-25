{ ... }:
let
  conf = import ../../incus/metrics/shared.nix;
  host = conf.hostname;
  port = conf.ports.viclogs;
in {
  services.vlagent = {
    enable = true;
    remoteWrite.url = "http://${host}:${toString port}/insert/native";
  };
}
