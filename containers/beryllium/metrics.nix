{ fqdns, ip, ports, ... }: {
  host = { ... }: {
    services.nginx.virtualHosts."${fqdns.server}" = {
      locations."= /_continuwuity/metrics".extraConfig = "return 403;";
    };
    services.nginx.virtualHosts."${fqdns.name}" = {
      locations."= /_continuwuity/metrics".extraConfig = "return 403;";
    };

    services.nginx.virtualHosts."${fqdns.metrics}" = {
      useACMEHost = "qtnet.work";
      forceSSL = true;

      locations."/" = {
        proxyPass = "http://${ip.client4}:${toString ports.grafana}";
        proxyWebsockets = true;
      };
    };
  };

  guest = { config, inputs, pkgs, ... }: let
    secret = "pm_" + (builtins.hashString "sha256" (
      "this secret... it's too insecure, isn't it?" +
      inputs.continuwuity.rev
    ));
  in {
    networking.firewall.allowedTCPPorts = [ ports.grafana ];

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

    services.matrix-continuwuity.settings.global = {
      allow_prometheus_metrics = true;
      prometheus_metrics_token = secret;
      allow_otlp = true;
    };
    services.matrix-continuwuity.extraEnvironment = {
      OTEL_EXPORTER_OTLP_ENDPOINT = "http://${ip.client4}:${toString ports.victraces_grpc}";
      OTEL_EXPORTER_OTLP_PROTOCOL = "grpc";
    };

    services.journald.upload = {
      enable = true;
      settings.Upload = {
        URL = "http://${ip.client4}:${toString ports.victraces_grpc}/insert/journald";
      };
    };

    systemd.services.grafana.serviceConfig.EnvironmentFile = "/binds/grafana_key";
    services.grafana = {
      enable = true;
      settings = {
        server = {
          http_addr = ip.client4;
          http_port = ports.grafana;
          domain = fqdns.metrics;
          enable_gzip = true;
        };
        "auth.anonymous".enabled = true;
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
              url = "http://${ip.client4}:${toString ports.vicmetrics}";
              isDefault = true;
              version = 2;
            }
            {
              name = "VictoriaLogs";
              type = "victoriametrics-logs-datasource";
              access = "proxy";
              url = "http://${ip.client4}:${toString ports.viclogs}";
              isDefault = true;
            }
            {
              name = "Jaeger";
              type = "jaeger";
              access = "proxy";
              url = "http://${ip.client4}:${toString ports.victraces}/select/jaeger";
              isDefault = true;
            }
            {
              name = "Tempo";
              type = "tempo";
              access = "proxy";
              url = "http://${ip.client4}:${toString ports.victraces}/select/tempo";
              isDefault = true;
            }
          ];
        };
      };
    };

    services.victoriametrics = {
      enable = true;
      extraOptions = [
        "-httpListenAddr=:${toString ports.vicmetrics}"
      ];

      prometheusConfig = {
        scrape_configs = [
          {
            job_name = "continuwuity";
            scheme = "https";
            metrics_path = "/_continuwuity/metrics";
            authorization = {
              credentials = secret;
            };
            static_configs = [
              {
                targets = [ "http://${ip.client4}:${toString ports.continuwuity}" ];
              }
            ];
          }
          {
            job_name = "rclone";
            scheme = "http";
            metrics_path = "/metrics";
            static_configs = [
              {
                targets = [ "http://${ip.host4}:${toString ports.rcrc}" ];
              }
            ];
          }
        ];
      };
    };

    services.victoriatraces = {
      enable = true;
      extraOptions = [
        "-httpListenAddr=:${toString ports.victraces}"
        "-otlpGRPCListenAddr=:${toString ports.victraces_grpc}"
      ];
    };

    services.victorialogs = {
      enable = true;
      extraOptions = [
        "-httpListenAddr=:${toString ports.viclogs}"
        "-retentionPeriod=14d"
      ];
    };
  };
}
