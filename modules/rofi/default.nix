{ config, pkgs, lib, home-manager, ... }:

{
  # TODO: Add sway keybinds directly
  home-manager.users.sherex = { pkgs, ... }: {
    programs.rofi = {
      enable = true;
      settings = {
        font = "hack 10";
        terminal = "${config.home-manager.users.sherex.programs.bash.sessionVariables.TERMINAL}";
        modi = "combi";
        show-icons = true;
        ssh-command = "{terminal} -e {ssh-client} {host} [-p {port}]";
	      combi-modi = "drun,ssh";
      };
      theme = "${ ./themes }/theme.rasi";
      plugins = with pkgs; [
        rofi-calc
      ];
    };
    home.packages = with pkgs; [
      # TODO: When sway is configured using home-manager,
      #       then enable rofi-bluetooth in the bluetooth module
      rofi-bluetooth
    ];
  };
}

