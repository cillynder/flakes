{ inputs, lib, modules, modulesPath, ... }: {
  networking.hostName = "alyssum";
  system.stateVersion = "25.11";
  time.timeZone = "Australia/Melbourne";

  age.secrets = {
    acme_dns.file = ../../secrets/acme_dns.age;
    passwd.file = ../../secrets/passwd.age;
    navidrome_env.file = ../../secrets/navidrome_env.age;
    wpa_conf = {
      file = ../../secrets/wpa_conf.age;
      path = "/etc/wpa_supplicant/imperative.conf";
      symlink = false;
    };
  };

  imports = with modules.system; [
    (modulesPath + "/profiles/qemu-guest.nix")
    home-manager

    base
    docker
    kernel
    incus
    nix-stable
    packages
    security
    tailscale
    vlagent

    modules.services.beszel-agent
    modules.services.nginx
    modules.services.syncthing

    inputs.c-amethyst.nixosModule
    inputs.c-emerald.nixosModule
    inputs.c-garnet.nixosModule

    ./filesystem.nix
    ./kernel.nix
    ./haos.nix
    ./home.syncthing.nix
    ./immich.nix
    ./networking.nix
    ./nix-serve.nix
    ./restic.nix
    ./samba.nix
    ./snapper.nix

    ../../users/hana
  ];

  me.environment = "headless";
  me.binds."/var/lib/docker" = "docker";
  services.syncthing.user = lib.mkForce "hana";
}
