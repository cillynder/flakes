{ config, pkgs, ... }:
let
  fqdn = "metrics.lava.moe";
  port = 19595;
in {
  age.secrets.grafana_key.file = ../../secrets/grafana_key.age;

  services.nginx.virtualHosts."${fqdn}" = {
    useACMEHost = "lava.moe";
    forceSSL = true;

    locations."/" = {
      proxyPass = "http://localhost:${toString port}";
      proxyWebsockets = true;
    };
  };

  systemd.services.grafana.serviceConfig.EnvironmentFile = config.age.secrets.grafana_key.path;
  services.grafana = {
    enable = true;
    settings = {
      server = {
        http_addr = "127.0.0.1";
        http_port = port;
        domain = fqdn;
        enable_gzip = true;
      };
      security.secret_key = "$__env{GRAFANA_KEY}";
      analytics.reporting_enabled = false;
    };
    #
    # declarativePlugins = with pkgs.grafanaPlugins; [
    #   victoriametrics-metrics-datasource
    # ];
    #
    # provision = {
    #   enable = true;
    #
    #   dashboards.settings.providers = [
    #     {
    #       name = "imperative dashbaords";
    #       disableDeletion = false;
    #       allowUiUpdates = true;
    #       options = {
    #         path = "${config.services.grafana.dataDir}/dashboards";
    #         foldersFromFilesStructure = true;
    #       };
    #     }
    #     {
    #       name = "declarative dashbaords";
    #       disableDeletion = true;
    #       allowUiUpdates = false;
    #       options = {
    #         path = ./dashboards;
    #         foldersFromFilesStructure = true;
    #       };
    #     }
    #   ];
    #
    #   datasources.settings = {
    #     apiVersion = 1;
    #     datasources = [
    #       {
    #         name = "VictoriaMetrics";
    #         type = "victoriametrics-metrics-datasource";
    #         access = "proxy";
    #         url = "http://${ip.client4}:${toString ports.vicmetrics}";
    #         isDefault = true;
    #       }
    #     ];
    #   };
    # };
  };
}
