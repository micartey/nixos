{ pkgs, ... }:

{
  profiles = [ "lenovo" ];

  # Stable path to the iGPU (card numbering is not fixed; PCI paths contain colons)
  services.udev.extraRules = ''
    SUBSYSTEM=="drm", KERNEL=="card*", KERNELS=="0000:04:00.0", SYMLINK+="dri/amd-igpu"
  '';

  environment.sessionVariables = {
    # Keep Hyprland (and Xwayland) off the dGPU so it can runtime-suspend
    AQ_DRM_DEVICES = "/dev/dri/amd-igpu";
    # Hardware video decode on the iGPU; nvidia-vaapi-driver keeps the dGPU awake
    LIBVA_DRIVER_NAME = "radeonsi";
  };

  environment.systemPackages = with pkgs; [
    nvtopPackages.full
  ];
}
