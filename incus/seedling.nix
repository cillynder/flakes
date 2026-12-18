{ callPackage, inputs, stdenv, ... }:
callPackage ./seed.nix {
  name = "seedling";
  systemConfig = import ./seedling-config.nix inputs stdenv.hostPlatform.system;
}
