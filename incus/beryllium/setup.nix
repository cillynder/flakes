{
  name = "beryllium";

  fqdns = {
    name = "qtnet.work";
    server = "beryllium.qtnet.work";
    metrics = "metrics.qtnet.work";
    livekit = "livekit.qtnet.work";
    mautrixProxy = "md-proxy.qtnet.work";
  };

  ports = {
    continuwuity = 6167;

    livekit = 7880;
    livekitJwt = 7881;
    livekitRtc = 7882;
    livekitStart = 50067;
    livekitEnd = 50167;

    mautrixDiscord = 29334;

    grafana = 3001;
    vicmetrics = 9428;
    victraces_grpc = 4317;
    rcrc = 3310;
  };
}
