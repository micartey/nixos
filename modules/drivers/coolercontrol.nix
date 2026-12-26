{ ... }:

{
  profiles = [ "lenovo" ];

  programs.coolercontrol = {
    enable = true;
  };

  # NVML polling keeps the dGPU out of runtime D3; monitor only the iGPU/hwmon
  systemd.services.coolercontrold.environment.CC_NVML = "OFF";
}
