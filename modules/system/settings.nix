{
  networking.hostName = "loki";
  time.timeZone = "Europe/Belgrade";
  system.stateVersion = "27.05";

  services = {
    speechd.enable = false;
    xserver.xkb.layout = "us";
  };
}
