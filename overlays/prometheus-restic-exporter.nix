self: super: {
  prometheus-restic-exporter = super.prometheus-restic-exporter.overrideAttrs (o: rec {
    version = "2.2.1";

    src = self.fetchFromGitHub {
      owner = "ngosang";
      repo = "restic-exporter";
      rev = version;
      hash = "sha256-MggDTbAbH99nOKM7YYFV/3f5dT59091gfoy5eO/XNeE=";
    };

    installPhase = ''
      runHook preInstall

      install -D -m0755 exporter/exporter.py $out/bin/restic-exporter.py
      substituteInPlace $out/bin/restic-exporter.py --replace-fail \"restic\" \"${self.lib.makeBinPath [ self.restic ]}/restic\"
      patchShebangs $out/bin/restic-exporter.py

      runHook postInstall
    '';
  });
}
