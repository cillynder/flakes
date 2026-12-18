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
  outputs = { nixpkgs, ... } @ inputs:
  let
    name = "metrics";
    shared = import ./shared.nix;
  in {
    nixosConfigurations."${name}-x86_64" = nixpkgs.lib.nixosSystem {
      system = "x86_64-linux";
      specialArgs = { inherit inputs; };
      modules = [
        ../base.nix
        (import ./configuration.nix shared)
      ];
    };

    nixosConfigurations."${name}-aarch64" = nixpkgs.lib.nixosSystem {
      system = "aarch64-linux";
      specialArgs = { inherit inputs; };
      modules = [
        ../base.nix
        (import ./configuration.nix shared)
      ];
    };

    nixosModule = { ... }: {
      imports = [ (import ./host.nix shared) ];
    };

    packages."x86_64-linux".default = let
      pkgs = import nixpkgs { system = "x86_64-linux"; };
    in pkgs.callPackage ../seed.nix {
      inherit name;
      systemConfig = inputs.self.nixosConfigurations."${name}-x86_64";
    };

    packages."aarch64-linux".default = let
      pkgs = import nixpkgs { system = "aarch64-linux"; };
    in pkgs.callPackage ../seed.nix {
      inherit name;
      systemConfig = inputs.self.nixosConfigurations."${name}-aarch64";
    };
  };
}
