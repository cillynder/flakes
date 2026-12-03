{ config, pkgs, ... }:
let
  cacheDir = "/persist/bucket_cache";
in {
  environment.systemPackages = [ pkgs.rclone ];
  age.secrets.rclone_beryllium.file = ../../secrets/rclone_beryllium.age;
  systemd.tmpfiles.rules = [
    # "d ${cacheDir} 700 ${uid} ${gid}"
    "d ${cacheDir} 700 - -"
    "h ${cacheDir} - - - - +C"
  ];

  fileSystems."/mnt/test" = {
    device = "b2:qtnetwork-media/";
    fsType = "rclone";
    options = [
      "ro"
      "nodev"
      "_netdev"
      "nofail"
      "allow_other"
      "args2env"
      "config=${config.age.secrets.rclone_beryllium.file}"
      "vfs_cache_mode=full"
      "vfs_cache_max_size=15G"
      "vfs_cache_min_free_space=15G"
      "vfs_refresh"
      "cache_dir=${cacheDir}"
      "no_modtime"
      "read_only"
    ];
  };
}
