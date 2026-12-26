{ lib, ... }:

{
  profiles = [ "lenovo" ];

  # nvidia-smi / nvtop polling resumes the dGPU from D3cold and drains the battery.
  # GPU usage then comes from amdgpu sysfs (see micartey/diutalia#1).
  programs.diutalia-shell.settings.systemMonitor.enableDgpuMonitoring = lib.mkForce false;
}
