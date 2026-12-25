{ config, lib, ... }: {
  networking.firewall.allowedTCPPorts = [ 80 443 ];
  networking.firewall.allowedUDPPorts = [ 443 ];
  security.acme = {
    acceptTerms = true;
    defaults = {
      email = "me@lava.moe";
      group = "nginx";
      dnsProvider = "cloudflare";
      dnsResolver = "1.1.1.1:53";
      environmentFile = config.age.secrets."acme_dns".path;
    };
    certs."lava.moe" = {
      extraDomainNames = [
        "*.lava.moe"
        "*.local.lava.moe"
      ];
    };
    certs."cilly.moe" = {};
    certs."cilly.dev" = {};
    certs."qtnet.work" = {
      extraDomainNames = [
        "*.qtnet.work"
        "*.staging.qtnet.work"
      ];
    };
  };

  systemd.services.nginx.after = lib.mkIf config.services.unbound.enable [ "unbound.service" ];
  systemd.services.nginx.requires = lib.mkIf config.services.unbound.enable [ "unbound.service" ];
  systemd.services.nginx-config-reload.after = lib.mkIf config.services.unbound.enable [ "unbound.service" ];
  systemd.services.nginx-config-reload.requires = lib.mkIf config.services.unbound.enable [ "unbound.service" ];
  services.nginx = {
    enable = true;
    enableReload = true;
    recommendedTlsSettings = true;
    recommendedOptimisation = true;
    recommendedGzipSettings = true;
    recommendedProxySettings = true;
    statusPage = config.services.vmagent.enable;

    commonHttpConfig = ''
      map $status $log_level {
        default  info;
        404      info;
        ~^4      warn;
        ~^5      error;
      }

      log_format json_combined escape=json
        '{'
            '"time":"$msec",'
            '"level":"$log_level",'
            '"remote_addr":"$remote_addr",'
            '"request":"$request",'
            '"request_time":$request_time,'
            '"host":"$host",'
            '"request_method":"$request_method",'
            '"request_uri":"$request_uri",'
            '"status":"$status",'
            '"body_bytes_sent":"$body_bytes_sent",'
            '"http_referer":"$http_referer",'
            '"http_user_agent":"$http_user_agent"'
        '}';

      access_log /var/log/nginx/access_json.log json_combined;
    '';
  };

  services.logrotate.settings.nginx = {
    rotate = 3;
    frequency = "daily";
  };
  services.vlagent.extraArgs = [
    "-fileCollector.glob=/var/log/nginx/access_json.log"
    "-fileCollector.extraFields=${builtins.toJSON { app = "nginx-access"; }}"
    "-fileCollector.glob=/var/log/nginx/error.log"
    "-fileCollector.extraFields=${builtins.toJSON { app = "nginx-error"; }}"
    "-fileCollector.streamFields=hostname,app"
    "-fileCollector.msgField=request"
  ];
  systemd.services.vlagent.serviceConfig.SupplementaryGroups = [ "nginx" ];

  services.prometheus.exporters.nginx.enable = config.services.vmagent.enable;
  services.vmagent.prometheusConfig.scrape_configs = [
    {
      job_name = "nginx";
      scheme = "http";
      metrics_path = "/metrics";
      static_configs = [{
        targets = [ "http://localhost:${toString config.services.prometheus.exporters.nginx.port}" ];
      }];
    }
  ];
}
