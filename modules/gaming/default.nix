{ config, pkgs, lib, ... }:

{
  users.users.sherex.extraGroups = ["gamemode"];
  programs.gamemode = {
    enable = true;
    enableRenice = true;
    settings = {
      general = {
        renice = 10;
      };

      gpu = {
        apply_gpu_optimisations = "accept-responsibility";
        gpu_device = 0;
        amd_performance_level = "high";
      };

      custom = {
        start = "${pkgs.libnotify}/bin/notify-send 'GameMode started'";
        end = "${pkgs.libnotify}/bin/notify-send 'GameMode ended'";
      };
    };
  };

  programs.steam = {
    enable = true;
    package = pkgs.steam.override {
      extraEnv = {
        DBUS_SYSTEM_BUS_ADDRESS="";
      };
    };
    extraCompatPackages = [
      pkgs.proton-ge-bin
    ];
    extraPackages = [
      pkgs.gamemode
      pkgs.gamescope
      pkgs.mangohud
    ];
    gamescopeSession = {
      enable = true;
      args = [
        "-W 3440"
        "-H 1440"
        "-w 1720"
        "-h 720"
        "--expose-wayland"
        #"-S integer"
        #"-r 120"
      ];
    };
  };

  home-manager.users.sherex = { pkgs, ... }: {
    home.packages = with pkgs; [
      vesktop
    ];
  };
}

