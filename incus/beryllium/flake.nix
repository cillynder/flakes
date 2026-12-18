{
  nixConfig = {
    extra-substituters = [
      "https://store.lava.moe?priority=4"
    ];
    extra-trusted-public-keys = [
      "store.lava.moe-1:rEUz0+ilezDEaxKoDpjzlD8G3+ZNAeP2rfykatgr0gI="
    ];
  };
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    continuwuity.url = "git+https://lab.lava.moe/qtnetwork/continuwuity?ref=qt";
  };
  outputs = { nixpkgs, ... } @ inputs:
  let
    setup = import ./setup.nix;

    continuwuity = import ./config/continuwuity.nix setup;
    livekit = import ./config/livekit.nix setup;
    metrics = import ./config/metrics.nix setup;
    mautrix-discord = import ./config/mautrix-discord.nix setup;

    inherit (setup) name;
  in {
    packages."aarch64-linux".continuwuity = inputs.continuwuity.packages.aarch64-linux.default;

    nixosConfigurations."${name}-x86_64" = nixpkgs.lib.nixosSystem {
      system = "x86_64-linux";
      specialArgs = { inherit inputs; };
      modules = [{
        imports = [
          ./base.nix
          continuwuity.guest
          livekit.guest
          metrics.guest
          mautrix-discord.guest
        ]; 
      }];
    };

    nixosConfigurations."${name}-aarch64" = nixpkgs.lib.nixosSystem {
      system = "aarch64-linux";
      specialArgs = { inherit inputs; };
      modules = [{
        imports = [
          ./base.nix
          continuwuity.guest
          livekit.guest
          metrics.guest
          mautrix-discord.guest
        ]; 
      }];
    };

    nixosModule = { ... }: {
      imports = [
        ./config/base.nix
        continuwuity.host
        livekit.host
        metrics.host
        mautrix-discord.host
      ];
    };
  };
}
