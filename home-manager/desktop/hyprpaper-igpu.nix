{ ... }:

{
  profiles = [ "lenovo" ];

  # hyprpaper enumerates every EGL/Vulkan vendor and opens /dev/nvidia0,
  # which keeps the dGPU out of runtime suspend. Restrict it to Mesa.
  systemd.user.services.hyprpaper.Service.Environment = [
    "__EGL_VENDOR_LIBRARY_FILENAMES=/run/opengl-driver/share/glvnd/egl_vendor.d/50_mesa.json"
    "VK_ICD_FILENAMES=/run/opengl-driver/share/vulkan/icd.d/radeon_icd.x86_64.json"
  ];
}
