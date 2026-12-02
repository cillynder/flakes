{ ... }: {
  system.stateVersion = "25.11";
  fileSystems."/var/lib/private" = {
    device = "/persist";
    fsType = "none";
    options = [ "bind" ];
  };
  # TODO: this should be generically set
  networking.useHostResolvConf = false;
  # TODO: link this with outer container's address
  networking.nameservers = [ "10.30.2.1" ];
}
