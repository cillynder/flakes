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
    home-manager.url = "github:nix-community/home-manager";
    home-manager.inputs.nixpkgs.follows = "nixpkgs";

    agenix.url = "github:ryantm/agenix";
    agenix.inputs.nixpkgs.follows = "nixpkgs";
    deploy-rs.url = "github:serokell/deploy-rs";
    deploy-rs.inputs.nixpkgs.follows = "nixpkgs";
    ncro.url = "github:manic-systems/ncro";
    ncro.inputs.nixpkgs.follows = "nixpkgs";
    neovim-nightly.url = "github:nix-community/neovim-nightly-overlay";
    neovim-nightly.inputs.nixpkgs.follows = "nixpkgs";

    aagl.url = "github:ezKEa/aagl-gtk-on-nix";
    catppuccin.url = "github:catppuccin/nix";
    catppuccin.inputs.nixpkgs.follows = "nixpkgs";
    catppuccin-palette = { url = "github:catppuccin/palette"; flake = false; };
    niri.url = "github:cillynder/niri/mini";
    niri.inputs.nixpkgs.follows = "nixpkgs";

    nix-gaming.url = "github:fufexan/nix-gaming";
    nix-index-database.url = "github:nix-community/nix-index-database";
    nix-index-database.inputs.nixpkgs.follows = "nixpkgs";
    spicetify-nix.url = "github:Gerg-L/spicetify-nix";
    spicetify-nix.inputs.nixpkgs.follows = "nixpkgs";

    # services
    niks3.url = "github:Mic92/niks3";
    vscode-server.url = "github:nix-community/nixos-vscode-server";
    pastel.url = "github:cillynder/pastel";
    stevenblack-hosts = { url = "github:StevenBlack/hosts"; flake = false; };
    website = { url = "github:cillynder/lavadesu.github.io/master"; flake = false; };

    # zsh plugins
    zsh-abbr = { url = "git+https://github.com/olets/zsh-abbr?submodules=1"; flake = false; };
    zsh-history-substring-search = { url = "github:zsh-users/zsh-history-substring-search"; flake = false; };
    fast-syntax-highlighting = { url = "github:zdharma-continuum/fast-syntax-highlighting"; flake = false; };
    pure = { url = "github:sindresorhus/pure"; flake = false; };

    # overlays
    linux-tkg = { url = "github:Frogging-Family/linux-tkg"; flake = false; };
    nvim-treesitter = { url = "github:nvim-treesitter/nvim-treesitter"; flake = false; };
    spotify-adblock = { url = "github:abba23/spotify-adblock"; flake = false; };
    tree-sitter-jsonc = { url = "gitlab:WhyNotHugo/tree-sitter-jsonc"; flake = false; };
    wine-discord-ipc-bridge = { url = "github:0e4ef622/wine-discord-ipc-bridge"; flake = false; };

    # containers
    c-amethyst.url = "path:./containers/amethyst";
    c-citrine.url = "path:./containers/citrine";
    c-diamond.url = "path:./containers/diamond";
    c-emerald.url = "path:./containers/emerald";
    c-fluorite.url = "path:./containers/fluorite";
    c-garnet.url = "path:./containers/garnet";
    c-hessonite.url = "path:./containers/openconnect";

    incus-beryllium.url = "path:./incus/beryllium";
    incus-metrics.url = "path:./incus/metrics";
  };

  outputs = { self, agenix, catppuccin, deploy-rs, nixpkgs, ... } @ inputs:
    let
      overlays = (import ./overlays)
        ++ [(final: prev: {
          me = prev.callPackage ./packages { inherit inputs; } // { inherit inputs; };
        })];

      patchOverlaysWithLinuxLava = nixpkgs: arch: ([(self: super: {
        linuxLavaNixpkgs = import nixpkgs {
          overlays = [ (import ./overlays/linux-lava.nix) ] ++ overlays;
          system = arch;
        };
      })] ++ overlays);

      _mkSystem =
        if !(self ? rev) then throw "Dirty git tree detected." else
        nixpkgs: name: arch: extraModules: isCi: nixpkgs.lib.nixosSystem {
          system = arch;
          modules = [
            ({
              nixpkgs.overlays = patchOverlaysWithLinuxLava nixpkgs arch;
            })
            agenix.nixosModules.age
            catppuccin.nixosModules.catppuccin
            (./hosts + "/${name}")
          ] ++ extraModules;
          specialArgs = {
            inherit inputs;
            modules = import ./modules { lib = nixpkgs.lib; };
            gcSecrets = if isCi
            then builtins.fromJSON (builtins.readFile "${self}/secrets.gcrypt_stub.json")
            else builtins.fromJSON (builtins.readFile "${self}/secrets.gcrypt/shared.json");
          };
        };

      mkSystem = nixpkgs: name: arch: extraModules: _mkSystem nixpkgs name arch extraModules false;
      mkSystemCi = nixpkgs: name: arch: extraModules: _mkSystem nixpkgs name arch extraModules true;
    in
    {
      nixosConfigurations."alyssum" = mkSystem nixpkgs "alyssum" "x86_64-linux" [];
      nixosConfigurations."anemone" = mkSystem nixpkgs "anemone" "x86_64-linux" [];
      nixosConfigurations."dandelion" = mkSystem nixpkgs "dandelion" "aarch64-linux" [];
      nixosConfigurations."hyacinth" = mkSystem nixpkgs "hyacinth" "x86_64-linux" [];

      nixosConfigurations."ci-alyssum" = mkSystemCi nixpkgs "alyssum" "x86_64-linux" [];
      nixosConfigurations."ci-anemone" = mkSystemCi nixpkgs "anemone" "x86_64-linux" [];
      nixosConfigurations."ci-dandelion" = mkSystemCi nixpkgs "dandelion" "aarch64-linux" [];
      nixosConfigurations."ci-hyacinth" = mkSystemCi nixpkgs "hyacinth" "x86_64-linux" [];

      nixosConfigurations."seedling-x86_64" = import ./incus/seedling-config.nix inputs "x86_64-linux";
      nixosConfigurations."seedling-aarch64" = import ./incus/seedling-config.nix inputs "aarch64-linux";

      packages."aarch64-linux" =
        let
          pkgs = import nixpkgs rec {
            overlays = (patchOverlaysWithLinuxLava nixpkgs system) ++ [
              inputs.neovim-nightly.overlays.default
            ];
            system = "aarch64-linux";
          };
        in
        {
          deploy-rs = inputs.deploy-rs.packages.aarch64-linux.deploy-rs;
          ncro = inputs.ncro.packages.aarch64-linux.ncro;
          seedling = pkgs.callPackage ./incus/seedling.nix { inherit inputs; };
        };
      packages."x86_64-linux" =
        let
          pkgs = import nixpkgs rec {
            overlays = (patchOverlaysWithLinuxLava nixpkgs system) ++ [
              inputs.neovim-nightly.overlays.default
            ];
            system = "x86_64-linux";
          };
        in
        {
          inherit (pkgs.me) linux-lava spotify-adblock;
          inherit (pkgs)
            eww
            hyprland
            koito
            neovim
            wpa_supplicant
            ;
          deploy-rs = inputs.deploy-rs.packages.x86_64-linux.deploy-rs;
          ncro = inputs.ncro.packages.x86_64-linux.ncro;
          niri = inputs.niri.packages.x86_64-linux.niri;
          linux-lava-ccache = pkgs.me.linux-lava.override { useCcache = true; };
          seedling = pkgs.callPackage ./incus/seedling.nix { inherit inputs; };
        };

      deploy.nodes.iodite = {
        hostname = "iodite";
        sshUser = "root";
        remoteBuild = true;
        profiles.system = {
          user = "root";
          path = deploy-rs.lib.aarch64-linux.activate.nixos inputs.incus-metrics.nixosConfigurations.metrics-aarch64;
        };
      };

      deploy.nodes.beryllium = {
        hostname = "beryllium";
        sshUser = "root";
        remoteBuild = true;
        profiles.system = {
          user = "root";
          path = deploy-rs.lib.aarch64-linux.activate.nixos inputs.incus-beryllium.nixosConfigurations.beryllium-aarch64;
        };
      };

      deploy.nodes.beryllium-staging = {
        hostname = "beryllium-staging";
        sshUser = "root";
        remoteBuild = true;
        profiles.system = {
          user = "root";
          path = deploy-rs.lib.x86_64-linux.activate.nixos inputs.incus-beryllium.nixosConfigurations.beryllium-staging-x86_64;
        };
      };

      deploy.nodes.alyssum = {
        hostname = "alyssum";
        sshUser = "root";
        fastConnection = true;
        profiles.system = {
          user = "root";
          path = deploy-rs.lib.x86_64-linux.activate.nixos self.nixosConfigurations.alyssum;
        };
      };
      deploy.nodes.dandelion = {
        hostname = "dandelion";
        sshUser = "root";
        remoteBuild = true;
        profiles.system = {
          user = "root";
          path = deploy-rs.lib.aarch64-linux.activate.nixos self.nixosConfigurations.dandelion;
        };
      };
    };
}
