inputs: system: inputs.nixpkgs.lib.nixosSystem {
  system = system;
  specialArgs = { inherit inputs; };
  modules = [
    "${inputs.nixpkgs}/nixos/modules/virtualisation/lxc-container.nix"
    ../modules/system/nix.nix
    (
      { pkgs, ... }:
      {
        networking.hostName = "";
        system.stateVersion = "27.05";
        environment.systemPackages = [ pkgs.neovim ];

        networking.firewall.trustedInterfaces = [ "tailscale0" ];
        services.tailscale = {
          enable = true;
          authKeyFile = "/tailscale_auth";
          openFirewall = true;
          useRoutingFeatures = "client";
        };
        systemd.services.tailscaled.serviceConfig.StandardOutput = "truncate:/run/tailscale.log";
      }
    )
  ];
}
