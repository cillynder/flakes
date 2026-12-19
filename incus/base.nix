{ config, inputs, lib, pkgs, ... }: {
  imports = [
    "${inputs.nixpkgs}/nixos/modules/virtualisation/lxc-container.nix"
    ../modules/system/nix.nix
  ];
  networking.hostName = "";
  system.stateVersion = "27.05";
  environment.systemPackages = [ pkgs.neovim ];

  networking.firewall.trustedInterfaces = [ "tailscale0" ];
  services.tailscale = {
    enable = true;
    authKeyFile = "/tailscale_auth";
    openFirewall = true;
    useRoutingFeatures = "client";
    extraSetFlags = [ "--accept-routes" ];
  };
  systemd.services.systemd-udev-trigger.enable = false; # silence udev log spam
  systemd.services.tailscaled.serviceConfig.StandardOutput = "truncate:/run/tailscale.log";
  systemd.services.tailscaled.serviceConfig.ExecStop = "${lib.getExe config.services.tailscale.package} logout";

  users.users.root.openssh.authorizedKeys.keys = [
    "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIPru5eTBvHJ4ZmrrzPRHCGM09wQP/ZHSaKYalDuBVO15 rin"
  ];
  services.openssh = {
    enable = true;
    settings.PermitRootLogin = "prohibit-password";
  };
}
