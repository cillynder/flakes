{ ... }: {
  services.nginx.virtualHosts."muse.lava.moe" = {
    useACMEHost = "lava.moe";
    forceSSL = true;
    locations."/".return = "404";
    locations."/share/" = {
      extraConfig = ''
        proxy_pass https://navia.lava.moe;
        proxy_set_header Host $proxy_host;
      '';
    };
  };
  services.nginx.virtualHosts."public-meadow.lava.moe" = {
    useACMEHost = "lava.moe";
    forceSSL = true;
    locations."/".proxyPass = "http://100.67.2.2";
  };
  services.nginx.virtualHosts."mbm.lava.moe" = {
    useACMEHost = "lava.moe";
    forceSSL = true;
    locations."/" = {
      extraConfig = ''
        proxy_pass http://100.67.2.1:5000;
        proxy_set_header Accept-Encoding "";
        sub_filter 'localhost:5000' 'mbm.lava.moe';
        sub_filter_once off;
        sub_filter_types text/css text/javascript application/json;
      '';
    };
  };
}
