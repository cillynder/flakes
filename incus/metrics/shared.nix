{
  fqdns = {
    grafana = "metrics.qtnet.work";
  };

  ports = {
    mautrixDiscord = 29334;

    grafana = 3001;
    vicmetrics = 9428;
    victraces_grpc = 4317;
  };
}
