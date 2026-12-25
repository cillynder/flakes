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
    # TODO: get rid of this sob
    ncro.url = "github:manic-systems/ncro";
    ncro.inputs.nixpkgs.follows = "nixpkgs";
  };
  outputs = inputs: let
    shared = import ./shared.nix;

    continuwuity = import ./config/continuwuity.nix shared;
    livekit = import ./config/livekit.nix shared;
    mautrix-discord = import ./config/mautrix-discord.nix shared;
  in (import ../flake_seed.nix {
    inherit inputs;
    name = shared.name;
    config = { imports = [
      ../base.nix
      ./logs.nix
      continuwuity.guest
      livekit.guest
      mautrix-discord.guest
    ]; };
    hostConfig = { imports = [
      ./host.nix
      continuwuity.host
      livekit.host
      mautrix-discord.host
    ]; };
    extraOutputs = {
      packages."aarch64-linux".continuwuity = inputs.continuwuity.packages.aarch64-linux.default;
    };
  });
}
