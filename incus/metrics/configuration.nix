shared: { config, pkgs, ... }: {
  networking.firewall.allowedTCPPorts = [ shared.ports.grafana ];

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
      "auth.anonymous".enabled = true;
      security.secret_key = "$__env{GRAFANA_KEY}";
      analytics.reporting_enabled = false;
    };

    declarativePlugins = with pkgs.grafanaPlugins; [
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
          }
        ];
      };
    };
  };

  services.victoriametrics = {
    enable = true;
    extraOptions = [
      "-httpListenAddr=:${toString shared.ports.vicmetrics}"
    ];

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
        # {
        #   job_name = "rclone";
        #   scheme = "http";
        #   metrics_path = "/metrics";
        #   static_configs = [
        #     {
        #       targets = [ "http://${ip.host4}:${toString ports.rcrc}" ];
        #     }
        #   ];
        # }
      ];
    };
  };

  services.victoriatraces = {
    enable = true;
    extraOptions = [
      "-otlpGRPCListenAddr=:${toString shared.ports.victraces_grpc}"
    ];
  };
}
