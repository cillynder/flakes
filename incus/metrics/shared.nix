{
  hostname = "iodite";

  fqdns = {
    grafana = "metrics.qtnet.work";
  };

  ports = {
    mautrixDiscord = 29334;

    grafana = 3001;
    vicmetrics = 9428;
    victraces_grpc = 4317;
  };

  continuwuity = {
    # TODO: move endpoint
    host = "http://10.30.2.2:6167";
    token = builtins.hashString "sha256" ''
      A big wall of text used to mean someone had a lot of thoughts to share.
      Sometimes they were all thoughts about Sherlock, but that's a risk you took.

      Now it just means someone left the word faucet running.
    '';
  };

}
