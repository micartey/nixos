{ pkgs, ... }:

let
  qpocketscope = pkgs.callPackage ../../pkgs/qpocketscope.nix { };
in
{
  profiles = [ "default" ];

  environment.systemPackages = [ qpocketscope ];
  services.udev.packages = [ qpocketscope ];
}
