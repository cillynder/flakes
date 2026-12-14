{ config, lib, pkgs, ... }: {
  programs.hyprland.enable = true;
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
