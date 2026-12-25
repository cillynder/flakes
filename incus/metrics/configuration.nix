shared: { config, pkgs, ... }: {
  networking.firewall.allowedTCPPorts = with shared.ports; [
    grafana
    vicmetrics
    viclogs
    victraces
    victraces_grpc
  ];

  systemd.tmpfiles.rules = [
    "d /persist/grafana 700 grafana grafana"
    "d /persist/grafana/dashboards 700 grafana grafana"
  ];
  fileSystems."${config.services.grafana.dataDir}" = {
    device = "/persist/grafana";
    fsType = "none";
    options = [ "bind" ];
  };
  fileSystems."/var/lib/private/${config.services.victoriametrics.stateDir}" = {
    device = "/persist/victoriametrics";
    fsType = "none";
    options = [ "bind" ];
  };
  fileSystems."/var/lib/private/${config.services.victorialogs.stateDir}" = {
    device = "/persist/victorialogs";
    fsType = "none";
    options = [ "bind" ];
  };
  fileSystems."/var/lib/private/${config.services.victoriatraces.stateDir}" = {
    device = "/persist/victoriatraces";
    fsType = "none";
    options = [ "bind" ];
  };

  systemd.services.grafana.serviceConfig.EnvironmentFile = "/binds/grafana_key";
  services.grafana = {
    enable = true;
    settings = {
      server = {
        http_addr = "";
        http_port = shared.ports.grafana;
        domain = shared.fqdns.grafana;
        enable_gzip = true;
      };
      "auth.anonymous".enabled = false;
      security.secret_key = "$__env{GRAFANA_KEY}";
      analytics.reporting_enabled = false;
    };

    declarativePlugins = with pkgs.grafanaPlugins; [
      jaeger
      tempo
      victoriametrics-logs-datasource
      victoriametrics-metrics-datasource
    ];

    provision = {
      enable = true;

      dashboards.settings.providers = [
        {
          name = "imperative dashbaords";
          disableDeletion = false;
          allowUiUpdates = true;
          options = {
            path = "${config.services.grafana.dataDir}/dashboards";
            foldersFromFilesStructure = true;
          };
        }
        {
          name = "declarative dashbaords";
          disableDeletion = true;
          allowUiUpdates = false;
          options = {
            path = ./dashboards;
            foldersFromFilesStructure = true;
          };
        }
      ];

      datasources.settings = {
        apiVersion = 1;
        datasources = [
          {
            name = "VictoriaMetrics";
            type = "victoriametrics-metrics-datasource";
            access = "proxy";
            url = "http://localhost:${toString shared.ports.vicmetrics}";
            isDefault = true;
            version = 2;
          }
          {
            name = "VictoriaLogs";
            type = "victoriametrics-logs-datasource";
            access = "proxy";
            url = "http://localhost:${toString shared.ports.viclogs}";
          }
          {
            name = "Jaeger (VictoriaTraces)";
            type = "jaeger";
            access = "proxy";
            url = "http://localhost:${toString shared.ports.victraces}/select/jaeger";
          }
          {
            name = "Tempo (VictoriaTraces)";
            type = "tempo";
            access = "proxy";
            url = "http://localhost:${toString shared.ports.victraces}/select/tempo";
          }
        ];
      };
    };
  };

  systemd.services."systemd-journal-upload".after = [ "victorialogs.service" ];
  systemd.services."systemd-journal-upload".bindsTo = [ "victorialogs.service" ];
  services.journald.upload = {
    enable = true;
    settings.Upload = {
      URL = "http://localhost:${toString shared.ports.viclogs}/insert/journald";
    };
  };

  services.victoriametrics = {
    enable = true;
    listenAddress=":${toString shared.ports.vicmetrics}";

    prometheusConfig = {
      scrape_configs = [
        {
          job_name = "continuwuity";
          scheme = "https";
          metrics_path = "/_continuwuity/metrics";
          authorization = {
            credentials = shared.continuwuity.token;
          };
          static_configs = [
            {
              targets = [ shared.continuwuity.host ];
            }
          ];
        }
        {
          job_name = "rclone";
          scheme = "http";
          metrics_path = "/metrics";
          static_configs = [
            {
              targets = [ "http://${shared.continuwuity.rcloneHost}:${shared.continuwuity.rclonePort}" ];
            }
          ];
        }
      ];
    };
  };

  services.victorialogs = {
    enable = true;
    listenAddress=":${toString shared.ports.viclogs}";
  };

  services.victoriatraces = {
    enable = true;
    listenAddress=":${toString shared.ports.victraces}";
    extraOptions = [
      "-otlpGRPCListenAddr=:${toString shared.ports.victraces_grpc}"
      "-retentionPeriod=3d"
    ];
  };
}
