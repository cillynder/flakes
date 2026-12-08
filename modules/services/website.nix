{ inputs, pkgs, ... }: let
  pastel = inputs.pastel.packages.${pkgs.system}.default;
in {
  services.nginx.virtualHosts = {
    "cilly.moe" = {
      useACMEHost = "cilly.moe";
      forceSSL = true;
      root = pastel.outPath;
    };
    "cilly.dev" = {
      useACMEHost = "cilly.dev";
      forceSSL = true;
      root = pastel.outPath;
    };
    "lava.moe" = {
      useACMEHost = "lava.moe";
      forceSSL = true;
      root = inputs.website.outPath;

      locations."= /.well-known/matrix/server".extraConfig = ''
        default_type text/plain;
        return 410 "peculiar";
      '';
    };
    "cdn.lava.moe" = {
      useACMEHost = "lava.moe";
      forceSSL = true;
      extraConfig = ''
        return 301 https://sh.lava.moe$request_uri;
      '';
    };
    "sh.lava.moe" = {
      useACMEHost = "lava.moe";
      forceSSL = true;
      root = "/persist/cdn";
    };
    "_" = {
      default = true;
      addSSL = true;
      # TODO generate this somewhere
      sslCertificate = "/persist/fakeCerts/fake.crt";
      sslCertificateKey = "/persist/fakeCerts/fake.key";
      extraConfig = ''
        return 444;
      '';
    };
  };
}
