{ ... }:
let
  conf = import ../../incus/metrics/shared.nix;
  host = conf.hostname;
  port = conf.ports.vicmetrics;
in {
  services.vmagent = {
    enable = true;
    remoteWrite.url = "http://${host}:${toString port}/api/v1/write";
  };
}
