{
  nixConfig = {
    extra-substituters = [
      "https://store.lava.moe?priority=4"
    ];
    extra-trusted-public-keys = [
      "store.lava.moe-1:rEUz0+ilezDEaxKoDpjzlD8G3+ZNAeP2rfykatgr0gI="
    ];
  };
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
  };
  outputs = { nixpkgs, ... } @ inputs: {
    nixosModule = import ./module.nix;

    nixosConfigurations = {
      seedling = inputs.nixpkgs.lib.nixosSystem {
        system = "x86_64-linux";
        modules = [
          "${inputs.nixpkgs}/nixos/modules/virtualisation/lxc-container.nix"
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
      };
    };
  };
}
