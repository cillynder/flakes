{ inputs, lib, modules, modulesPath, ... }: {
  networking.hostName = "dandelion";
  system.stateVersion = "23.11";
  time.timeZone = "Australia/Melbourne";

  age.secrets = {
    acme_dns.file = ../../secrets/acme_dns.age;
    slskd_env.file = ../../secrets/slskd_env.age;
    wg_dandelion.file = ../../secrets/wg_dandelion.age;
  };

  imports = with modules.system; [
    (modulesPath + "/profiles/qemu-guest.nix")
    home-manager

    base
    docker
    incusv2
    kernel
    nix
    packages
    security
    tailscale
    vlagent
    wireguard

    modules.services.banksia
    modules.services.beszel-agent
    modules.services.beszel-hub
    modules.services.gatus
    modules.services.nginx
    modules.services.searxng
    modules.services.unbound
    modules.services.website

    inputs.incus-beryllium.nixosModule
    inputs.incus-metrics.nixosModule

    # inputs.c-beryllium.nixosModule
    inputs.c-citrine.nixosModule
    inputs.c-diamond.nixosModule
    # inputs.c-fluorite.nixosModule

    ./filesystem.nix
    ./kernel.nix
    ./immich-proxy.nix
    ./networking.nix
    ./niks3.nix
    ./nginx.nix
    ./restic.nix

    ../../users/hana
  ];

  me.environment = "headless";
  me.binds."/var/lib/docker" = "docker";

  users.users.root.openssh.authorizedKeys.keys = [
    "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIPru5eTBvHJ4ZmrrzPRHCGM09wQP/ZHSaKYalDuBVO15 rin"
  ];
  services.openssh.settings.PermitRootLogin = lib.mkForce "prohibit-password";
}
