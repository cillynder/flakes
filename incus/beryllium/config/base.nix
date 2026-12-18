{ pkgs, ... }: {
  # TODO: copied from seedling, uuuuuuuu
  networking.hostName = "";
  system.stateVersion = "25.11";
  environment.systemPackages = [ pkgs.neovim ];

  networking.firewall.trustedInterfaces = [ "tailscale0" ];
  services.tailscale = {
    enable = true;
    authKeyFile = "/tailscale_auth";
    openFirewall = true;
    useRoutingFeatures = "client";
  };
  systemd.services.tailscaled.serviceConfig.StandardOutput = "truncate:/run/tailscale.log";

  users.users.root.openssh.authorizedKeys.keys = [
    "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIPru5eTBvHJ4ZmrrzPRHCGM09wQP/ZHSaKYalDuBVO15 rin"
  ];
  services.openssh = {
    enable = true;
    settings.PermitRootLogin = "prohibit-password";
  };

  fileSystems."/var/lib/private" = {
    device = "/persist";
    fsType = "none";
    options = [ "bind" ];
  };
}
