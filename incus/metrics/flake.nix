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
    # TODO: get rid of this sob
    ncro.url = "github:manic-systems/ncro";
    ncro.inputs.nixpkgs.follows = "nixpkgs";
  };
  outputs = inputs: let
    shared = import ./shared.nix;
  in (import ../flake_seed.nix {
    inherit inputs;
    name = "metrics";
    config = import ./configuration.nix shared;
    hostConfig = import ./host.nix shared;
  });
}
