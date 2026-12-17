{ inputs, runCommand, stdenv, ... }:
let
  system = import ./seedling-config.nix inputs stdenv.hostPlatform.system;
  metadata = system.config.system.build.metadata;
  squashfs = system.config.system.build.squashfs;
in
runCommand "seedling" {} ''
  mkdir -p $out/bin $out/share
  cp ${metadata}/tarball/*.tar.xz $out/metadata.tar.xz
  cp ${squashfs}/*.squashfs $out/root.squashfs
''
