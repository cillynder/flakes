{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    continuwuity.url = "git+https://lab.lava.moe/qtnetwork/continuwuity?ref=qt";
  };
  outputs = { nixpkgs, ... } @ inputs: {
    packages."aarch64-linux".continuwuity = inputs.continuwuity.packages.aarch64-linux.default;

    nixosModule = { config, ... }:
    let
      setup = import ./setup.nix;

      continuwuity = import ./continuwuity.nix setup;
      livekit = import ./livekit.nix setup;
      metrics = import ./metrics.nix setup;
      mautrix-discord = import ./mautrix-discord.nix setup;

      inherit (setup) ip name;
    in {
      age.secrets.grafana_key.file = ../../secrets/grafana_key.age;
      age.secrets.mautrix_discord_env.file = ../../secrets/mautrix_discord_env.age;
      age.secrets.rclone_beryllium.file = ../../secrets/rclone_beryllium.age;

      imports = [
        continuwuity.host
        livekit.host
        metrics.host
        mautrix-discord.host
      ];

      networking.nat = {
        enable = true;
        enableIPv6 = true;
        internalInterfaces = [ "ve-${name}" ];
      };

      systemd.tmpfiles.rules = [ "d /persist/containers/${name} 700 root root" ];
      me.beszel.containers = [ name ];
      containers.${name} = {
        autoStart = true;
        privateNetwork = true;
        hostAddress = ip.host4;
        localAddress = ip.client4;
        # hostAddress6 = host6;
        # localAddress6 = client6;
        nixpkgs = nixpkgs;
        ephemeral = true;
        config = { imports = [
          ./base.nix
          continuwuity.guest
          livekit.guest
          metrics.guest
          mautrix-discord.guest
        ]; };
        specialArgs = { inherit inputs; };

        bindMounts."persist" = {
          hostPath = "/persist/containers/${name}";
          mountPoint = "/persist";
          isReadOnly = false;
        };

        bindMounts."rclone_beryllium" = {
          hostPath = config.age.secrets.rclone_beryllium.path;
          mountPoint = "/binds/rclone_beryllium";
          isReadOnly = true;
        };

        bindMounts."grafana_key" = {
          hostPath = config.age.secrets.grafana_key.path;
          mountPoint = "/binds/grafana_key";
          isReadOnly = true;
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
