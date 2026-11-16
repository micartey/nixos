{ ... }:

{
  profiles = [ "default" ];

  programs.ausweisapp = {
    enable = true;
    openFirewall = true;
  };
}
