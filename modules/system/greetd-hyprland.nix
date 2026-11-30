{ config, lib, pkgs, ... }: {
  programs.hyprland.enable = true;
  programs.hyprland.package = pkgs.hyprland.overrideAttrs (o: {
    version = "0.56.2";
    src = pkgs.fetchFromGitHub {
      owner = "hyprwm";
      repo = "hyprland";
      tag = "v0.56.2";
      hash = "sha256-IptZjFf/bE9lv8SQLef4Wmn3KOs3BwchYr6aFcCJ9NI=";
    };
    postPatch = lib.replaceStrings ["start/CMakeLists.txt"] ["CMakeLists.txt start/CMakeLists.txt"] o.postPatch;
  });
  security.wrappers.Hyprland = {
    owner = "root";
    group = "root";
    capabilities = "cap_sys_nice+ep";
    source = lib.getExe config.programs.hyprland.package;
  };
  services.greetd = {
    enable = true;
    settings = {
      default_session = {
        command = "${pkgs.tuigreet}/bin/tuigreet --remember --asterisks --time --cmd 'niri-session'";
        user = "greeter";
      };

      initial_session = {
        command = "start-hyprland";
        user = "rin";
      };
    };
  };
}
