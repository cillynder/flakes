{ name, systemConfig, runCommand, ... }:
let
  metadata = systemConfig.config.system.build.metadata;
  squashfs = systemConfig.config.system.build.squashfs;
in
runCommand name {} ''
  mkdir -p $out/bin $out/share
  cp ${metadata}/tarball/*.tar.xz $out/metadata.tar.xz
  cp ${squashfs}/*.squashfs $out/root.squashfs
''
