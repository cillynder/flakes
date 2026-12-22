{
  inputs,
  name,
  config,
  hostConfig,
  extraOutputs ? {},
}: let
  nixpkgs = inputs.nixpkgs;
in nixpkgs.lib.recursiveUpdate {
  nixosModule = { ... }: {
    imports = [ hostConfig ];
  };

  nixosConfigurations."${name}-x86_64" = nixpkgs.lib.nixosSystem {
    system = "x86_64-linux";
    specialArgs = { inherit inputs; };
    modules = [
      ./base.nix
      config
    ];
  };

  nixosConfigurations."${name}-aarch64" = nixpkgs.lib.nixosSystem {
    system = "aarch64-linux";
    specialArgs = { inherit inputs; };
    modules = [
      ./base.nix
      config
    ];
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
} extraOutputs
