self: super: {
  hyprland = super.hyprland.overrideAttrs (o: {
    version = "0.56.2";
    src = self.fetchFromGitHub {
      owner = "hyprwm";
      repo = "hyprland";
      tag = "v0.56.2";
      hash = "sha256-IptZjFf/bE9lv8SQLef4Wmn3KOs3BwchYr6aFcCJ9NI=";
    };
    postPatch = self.lib.replaceStrings ["start/CMakeLists.txt"] ["CMakeLists.txt start/CMakeLists.txt"] o.postPatch;
  });
}
