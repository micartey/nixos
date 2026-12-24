{ lib, pkgs, ... }:

let
  mkLua = lib.generators.mkLuaInline;

  internalMonitor = {
    output = "eDP-1";
    mode = "3072x1920@60.00000";
    position = "0x0";
    scale = 2;
  };

  internalMonitorLua = ''{ output = "${internalMonitor.output}", mode = "${internalMonitor.mode}", position = "${internalMonitor.position}", scale = ${toString internalMonitor.scale}, disabled = false }'';
in
{
  # Docked lid handling: disable eDP-1 while the lid is closed AND an external
  # monitor is connected, so its workspaces migrate to the external displays.
  # Re-checked on lid switch, hotplug and startup; never leaves zero outputs.
  wayland.windowManager.hyprland.extraConfig = ''
    local internal_monitor = "eDP-1"
    local internal_panel_off = nil

    local function lid_closed()
      local f = io.open("/proc/acpi/button/lid/LID0/state", "r")
      if not f then
        return false
      end
      local state = f:read("a") or ""
      f:close()
      return state:find("closed", 1, true) ~= nil
    end

    local function external_monitor_count(ignore)
      local count = 0
      for _, mon in ipairs(hl.get_monitors()) do
        if mon.name ~= internal_monitor and mon.name ~= ignore then
          count = count + 1
        end
      end
      return count
    end

    local function sync_internal_panel(ignore)
      if #hl.get_monitors() == 0 then
        return
      end
      local want_off = lid_closed() and external_monitor_count(ignore) > 0
      if want_off == internal_panel_off then
        return
      end
      internal_panel_off = want_off
      if want_off then
        hl.monitor({ output = internal_monitor, disabled = true })
      else
        hl.monitor(${internalMonitorLua})
      end
    end

    hl.bind("switch:on:Lid Switch", function() sync_internal_panel() end, { locked = true })
    hl.bind("switch:off:Lid Switch", function() sync_internal_panel() end, { locked = true })
    hl.on("monitor.added", function() sync_internal_panel() end)
    hl.on("monitor.removed", function(mon) sync_internal_panel(mon and mon.name) end)
    hl.on("hyprland.start", function() sync_internal_panel() end)
    sync_internal_panel()
  '';

  wayland.windowManager.hyprland.settings = {
    monitor = lib.mkForce [
      internalMonitor
      {
        output = "Unknown-1";
        disabled = true;
      }
    ];

    config = {
      scrolling.column_width = lib.mkForce 0.85;
      input.touchpad.natural_scroll = lib.mkForce true;
    };

    on._args = lib.mkForce [
      "hyprland.start"
      (mkLua ''
        function()
          hl.exec_cmd("wl-paste --type text --watch cliphist store")
          hl.exec_cmd("brightnessctl set 55%")
        end
      '')
    ];

    # Scrolling only on the internal display; external monitors use the default (dwindle)
    workspace_rule = lib.mkForce [
      {
        workspace = "m[eDP-1]";
        layout = "scrolling";
      }
    ];
  };

  home.packages = with pkgs; [
    brightnessctl
    davinci-resolve
    lunar-client
    wineWow64Packages.waylandFull
  ];

  xdg.desktopEntries.davinci-custom = {
    name = "Davinci Resolve (Fix)";
    genericName = "Video Editor";
    comment = "Davinci Resolve with AMD launch fixes";
    exec = "env ROC_ENABLE_PRE_VEGA=1 RUSTICL_ENABLE=amdgpu,amdgpu-pro,radv,radeon DRI_PRIME=1 QT_QPA_PLATFORM=xcb davinci-resolve";
    icon = "davinci-resolve";
  };
}
