{ pkgs, ... }:

let
  fsrcnnx = features: hash: pkgs.fetchurl {
    url = "https://github.com/igv/FSRCNN-TensorFlow/releases/download/1.1/FSRCNNX_x2_${features}-0-4-1.glsl";
    inherit hash;
  };
in
{
  profiles = [ "default" ];

  catppuccin.mpv.enable = false; # This needs to be disabled for mpvconf to be written
  programs.mpv.enable = true;

  home.file = {
    shaders = {
      source =
        pkgs.runCommand "mpv-shaders"
          {
            buildInputs = [ pkgs.unzip ];
            shadersZip = ../../dots/mpv/shaders.zip;
            model16 = fsrcnnx "16" "sha256-1aJKJx5dmj9/egU7FQxGCkTCWzz393CFfVfMOi4cmWU=";
            model8 = fsrcnnx "8" "sha256-6ADbxcHJUYXMgiFsWXckUz/18ogBefJW7vYA8D6Nwq4=";
          }
          ''
            mkdir -p "$out"
            unzip -j "$shadersZip" -d "$out"
            # Use the lighter network at 2x resolution. Each model checks the remaining scale.
            cat "$model16" "$model8" ${../../dots/mpv/FSRCNNX_Finish.glsl} > "$out/FSRCNNX_HQ.glsl"
            # Keep MAIN available for texture-aware blending with the restored image.
            substitute "$out/Anime4K_Restore_CNN_Soft_M.glsl" restore.glsl \
              --replace-fail '//!SAVE MAIN' '//!SAVE RESTORED'
            {
              cat "$model16" restore.glsl
              echo
              cat ${../../dots/mpv/Hybrid_Blend.glsl} "$out/Anime4K_Upscale_CNN_x2_M.glsl"
              echo
              cat ${../../dots/mpv/Hybrid_Detail.glsl}
            } > "$out/FSRCNNX_Anime4K.glsl"
            cp ${../../dots/mpv/Acerola_ASCII.glsl} "$out/Acerola_ASCII.glsl"
            cp ${../../dots/mpv/Acerola_ASCII_Black_White.glsl} "$out/Acerola_ASCII_Black_White.glsl"
            substitute "$out/Acerola_ASCII_Black_White.glsl" "$out/Acerola_ASCII_Color.glsl" \
              --replace-fail '#define ASCII_COLOR 0' '#define ASCII_COLOR 1'
            cp ${../../dots/mpv/Acerola_ASCII_Color_Ultra.glsl} "$out/Acerola_ASCII_Color_Ultra.glsl"
            cp ${../../dots/mpv/ASCII_Connected.glsl} "$out/ASCII_Connected.glsl"
            cp ${../../dots/mpv/ASCII_Color_1x1.glsl} "$out/ASCII_Color_1x1.glsl"
            cp ${../../dots/mpv/Acerola_ASCII_Custom.glsl} "$out/Acerola_ASCII_Custom.glsl"
            cp ${../../dots/mpv/Acerola_Kuwahara.glsl} "$out/Acerola_Kuwahara.glsl"
          '';
      target = ".config/mpv/shaders";
    };

    inputconf = {
      source = ../../dots/mpv/input.conf;
      target = ".config/mpv/input.conf";
    };

    mpvconf = {
      source = ../../dots/mpv/mpv.conf;
      target = ".config/mpv/mpv.conf";
    };
  };
}
