{ pkgs, ... }:

{
  profiles = [ "lenovo" ];

  services.ollama = {
    enable = true;
    package = pkgs.ollama-vulkan;
    # Inference on the dGPU only; it wakes while a model is loaded and can
    # runtime-suspend again after keep-alive unloads it
    environmentVariables.VK_ICD_FILENAMES = "/run/opengl-driver/share/vulkan/icd.d/nvidia_icd.json";
  };
}
