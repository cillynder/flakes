{ config, lib, options, ... }: lib.mkMerge [
  (lib.mkIf (config.boot.isContainer) {
    services.beszel.agent.environmentFile = "/binds/beszel_token";
  })

  (lib.mkIf (!config.boot.isContainer) (lib.optionalAttrs (options ? age) {
    age.secrets."beszel_token".file = ../../secrets/beszel_token.age;
    services.beszel.agent.environmentFile = config.age.secrets."beszel_token".path;

    containers = lib.genAttrs config.me.beszel.containers (ct: {
      config.imports = [ ./beszel-agent.nix ];
      bindMounts."beszel_token" = {
        hostPath = config.age.secrets."beszel_token".path;
        mountPoint = "/binds/beszel_token";
      };
    });

    services.beszel.agent.smartmon.enable = true;
  }))

  {
    services.beszel.agent = {
      enable = true;
      environment = {
        # avoiding IFD but ideally should be beszel_ed25519.pub
        KEY = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIMiJ7dD8Ufdb+K+32PEj8YnNfPyaDIRNkVNYWXVwXOAI beszel";
        # should ideally share with beszel-hub.nix but oh well
        HUB_URL = "https://health.lava.moe";
      };
    };
  }
]
