self: super: {
  koito = super.koito.overrideAttrs (o: rec {
    version = "0.3.3";
    src = self.fetchFromGitHub {
      owner = "gabehf";
      repo = "koito";
      rev = "v${version}";
      hash = "sha256-vFTTmtdkmh9ZBlZGSzJg+xJNKzWGysRd5GJAhPtQw6Q=";

      # Remove when upstream updates to Yarn 4.15
      # https://github.com/gabehf/Koito/blob/main/client/package.json#L44
      postFetch = ''
        cd $out/client
        patch -p1 < ${
          (self.substitute {
            src = "${super.path}/pkgs/by-name/ko/koito/yarn-fix.patch";
            substitutions = [
              "--replace-fail"
              "YARN_LOCKFILE_VERSION_PLACEHOLDER"
              self.yarn-berry_4.lockfileVersion
            ];
          })
        }
      '';
    };

    vendorHash = "sha256-sBFZYvYYcQXl+CQetwzwg7nSpSpPcMM3yx+5J1Wihto=";
  });
}
