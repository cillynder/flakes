{
  name = "beryllium-staging";

  # for livekit forwarding
  ip = "100.68.5.234";

  fqdns = rec {
    name = "staging.qtnet.work";
    server = "beryllium." + name;
    livekit = "livekit." + name;
    mautrixProxy = "md-proxy." + name;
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
