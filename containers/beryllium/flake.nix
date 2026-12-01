{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    continuwuity.url = "git+https://lab.lava.moe/qtnetwork/continuwuity?ref=qt";
  };
  outputs = { nixpkgs, ... } @ inputs: {
    packages."aarch64-linux".continuwuity = inputs.continuwuity.packages.aarch64-linux.default;

    nixosConfigurations.container = nixpkgs.lib.nixosSystem {
      modules = [ ./configuration.nix ];
    };
    nixosModule = { config, ... }:
    let
      name = "beryllium";
      fqdns = {
        name = "qtnet.work";
        server = "beryllium.qtnet.work";
        livekit = "livekit.qtnet.work";
        mautrixProxy = "md-proxy.qtnet.work";
      };
      subnetId = "2";

      subnet6 = x: "fd0d:1::${subnetId}:${toString x}";
      host6 = subnet6 1;
      client6 = subnet6 2;

      subnet4 = x: "10.30.${subnetId}.${toString x}";
      host4 = subnet4 1;
      client4 = subnet4 2;

      # addresses = [ client4 client6 ];
      addresses = [ client4 ];

      ports = {
        continuwuity = 6167;
        livekit = 7880;
        livekitJwt = 7881;
        livekitRtc = 7882;
        livekitStart = 50067;
        livekitEnd = 50167;

        mautrixDiscord = 29334;
      };
    in {
      age.secrets.mautrix_discord_env.file = ../../secrets/mautrix_discord_env.age;

      networking.nat = {
        enable = true;
        enableIPv6 = true;
        internalInterfaces = [ "ve-${name}" ];
      };
      networking.firewall = {
        allowedTCPPorts = [ ports.livekitRtc ];
        allowedUDPPortRanges = [ { from = ports.livekitStart; to = ports.livekitEnd; } ];
      };

      services.nginx.virtualHosts."${fqdns.server}" = {
        useACMEHost = "qtnet.work";
        forceSSL = true;
        locations."/".extraConfig = "return 302 'https://qtnet.work';";
        locations."/.well-known/matrix".proxyPass = "http://${client4}:${toString ports.continuwuity}";
        locations."/_matrix" = {
          proxyPass = "http://${client4}:${toString ports.continuwuity}";
          extraConfig = ''
            client_max_body_size 500M;
          '';
        };
        locations."/_conduwuit".proxyPass = "http://${client4}:${toString ports.continuwuity}";
        locations."/_continuwuity".proxyPass = "http://${client4}:${toString ports.continuwuity}";
      };

      services.nginx.virtualHosts."${fqdns.name}" = {
        useACMEHost = "qtnet.work";
        forceSSL = true;
        locations."/_continuwuity".proxyPass = "http://${client4}:${toString ports.continuwuity}";
        locations."/.well-known/matrix".proxyPass = "http://${client4}:${toString ports.continuwuity}";
      };

      services.nginx.virtualHosts."${fqdns.livekit}" = {
        useACMEHost = "qtnet.work";
        forceSSL = true;
        locations."~ ^/(sfu/get|healthz|get_token)" = {
          extraConfig = ''
            proxy_buffering off;
          '';
          proxyPass = "http://${client4}:${toString ports.livekitJwt}";
        };
        locations."/" = {
          proxyPass = "http://${client4}:${toString ports.livekit}";
          proxyWebsockets = true;
        };
      };

      services.nginx.virtualHosts."${fqdns.mautrixProxy}" = {
        useACMEHost = "qtnet.work";
        forceSSL = true;
        locations."/" = {
          proxyPass = "http://${client4}:${toString ports.mautrixDiscord}";
          proxyWebsockets = true;
        };
      };

      systemd.tmpfiles.rules = [ "d /persist/containers/${name} 755 root users" ];
      containers.${name} = {
        autoStart = true;
        privateNetwork = true;
        hostAddress = host4;
        localAddress = client4;
        # hostAddress6 = host6;
        # localAddress6 = client6;
        nixpkgs = nixpkgs;
        ephemeral = true;
        config = { imports = [ ./configuration.nix ]; };
        specialArgs = { inherit addresses fqdns inputs ports; };

        bindMounts."persist" = {
          hostPath = "/persist/containers/${name}";
          mountPoint = "/persist";
          isReadOnly = false;
        };

        bindMounts."mautrix_discord_env" = {
          hostPath = config.age.secrets.mautrix_discord_env.path;
          mountPoint = "/binds/mautrix_discord_env";
          isReadOnly = true;
        };
      };
    };
  };
}
