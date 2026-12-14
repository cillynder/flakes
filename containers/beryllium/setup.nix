let
  subnetId = "2";
  subnet6 = x: "fd0d:1::${subnetId}:${toString x}";
  subnet4 = x: "10.30.${subnetId}.${toString x}";
in {
  name = "beryllium";

  fqdns = {
    name = "qtnet.work";
    server = "beryllium.qtnet.work";
    metrics = "metrics.qtnet.work";
    livekit = "livekit.qtnet.work";
    mautrixProxy = "md-proxy.qtnet.work";
  };

  ip = rec {
    host6 = subnet6 1;
    client6 = subnet6 2;

    host4 = subnet4 1;
    client4 = subnet4 2;

    # addresses = [ client4 client6 ];
    addresses = [ client4 ];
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
    vicmetrics = 8428;
    viclogs = 9428;
    victraces = 10428;
    victraces_grpc = 4317;
    rcrc = 3310;
  };
}
