{ lib, pkgs, ... }:

let
  # amdgpu ABM (adaptive backlight): 0 = off, 4 = most aggressive
  panelPowerSavingsBattery = "2";

  panelPowerSavings = pkgs.writeShellScript "panel-power-savings" ''
    level=0
    for ac in /sys/class/power_supply/ADP*/online; do
      [ "$(cat "$ac")" = "0" ] && level=${panelPowerSavingsBattery}
    done
    for f in /sys/class/drm/card*-eDP-*/amdgpu/panel_power_savings; do
      [ -w "$f" ] && echo "$level" > "$f"
    done
    exit 0
  '';
in
{
  profiles = [ "lenovo" ];

  boot.kernelParams = [ "amd_pstate=active" ];

  services.tlp.enable = lib.mkForce false;
  services.auto-cpufreq = {
    enable = true;
    settings = {
      battery = {
        governor = "powersave";
        energy_performance_preference = "power";
        platform_profile = "low-power";
        turbo = "never";

        enable_thresholds = true;
        ideapad_laptop_conservation_mode = true;
      };
      charger = {
        governor = "performance";
        platform_profile = "balanced";
        turbo = "auto";
      };
    };
  };

  # Toggle amdgpu panel power savings on AC/battery changes and at amdgpu probe
  services.udev.extraRules = ''
    SUBSYSTEM=="power_supply", KERNEL=="ADP*", RUN+="${panelPowerSavings}"
    SUBSYSTEM=="drm", KERNEL=="card*-eDP-*", ACTION=="add", RUN+="${panelPowerSavings}"
  '';
}
