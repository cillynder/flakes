{ config, inputs, lib, pkgs, ... }:
let
  skip = lib.mkIf (lib.versionAtLeast (lib.getVersion config.services.ncro.package) "2.5.0") "skip";

  alyssum-sub = if
    config.networking.hostName == "alyssum" ||
    config.networking.hostName == "dandelion"
  then [] else [{
    url = "https://alyssum-store.lava.moe";
    priority = 10;
    public_key = "alyssum-store.lava.moe-1:MsqKbJYYUfUof3gYFgqTZbJZew2Z49i3U53b8oitvi0=";
    on_unavailable = skip;
  }];

  port = 9730;
in {
  imports = [ inputs.ncro.nixosModules.ncro ];
  nix = {
    nixPath = [ "nixpkgs=${inputs.nixpkgs}" ];
    package = pkgs.nixVersions.latest;

    settings = rec {
      extra-sandbox-paths = lib.mkIf config.programs.ccache.enable [ config.programs.ccache.cacheDir ];
      substituters = lib.mkForce [ "http://localhost:${toString port}" ];
      trusted-substituters = substituters;
      trusted-users = [ "root" "rin" ];
    };

    extraOptions = ''
      experimental-features = nix-command flakes
    '';
  };
  nixpkgs.config.allowUnfree = true;
  programs.nh.enable = true;

  services.ncro = {
    enable = true;
    port = port;
    settings = {
      upstreams = alyssum-sub ++ [
        {
          url = "https://store.lava.moe";
          priority = 5;
          public_key = "store.lava.moe-1:rEUz0+ilezDEaxKoDpjzlD8G3+ZNAeP2rfykatgr0gI=";
          on_unavailable = skip;
        }
        {
          url = "https://cache.nixos.org";
          priority = 15;
          public_key = "cache.nixos.org-1:6NCHdD59X431o0gWypbMrAURkbJ16ZPMQFGspcDShjY=";
        }
        {
          url = "https://lava.cachix.org";
          priority = 15;
          public_key = "lava.cachix.org-1:8lTWI/3IKWHByzzYHZySunMPYs2eAJw2duL+uLZkSy0=";
          on_unavailable = skip;
        }
        {
          url = "https://nix-gaming.cachix.org";
          priority = 15;
          public_key = "nix-gaming.cachix.org-1:nbjlureqMbRAxR1gJ/f3hxemL9svXaZF/Ees8vCUUs4=";
          on_unavailable = skip;
        }
      ];
      logging.timestamps = false;
    };
  };
}
