{
  inputs,
  lib,
  pkgs,
  ...
}:

{
  imports = [
    inputs.nixos-hardware.nixosModules.lenovo-yoga-7-14ARH7-nvidia
  ];

  hardware.lenovoLegionLinux.enable = true;
  hardware.nvidia.powerManagement.finegrained = true;
  # Video decode runs on the iGPU (radeonsi); nvidia-vaapi-driver would wake the dGPU
  hardware.nvidia.videoAcceleration = false;
  # Power the dGPU down during s2idle suspend (firmware has no S3)
  boot.extraModprobeConfig = ''
    options nvidia NVreg_EnableS0ixPowerManagement=1
  '';
  hardware.bluetooth.powerOnBoot = lib.mkForce false;
  services.upower.enable = true;

  environment.systemPackages = [ pkgs.brightnessctl ];
}
