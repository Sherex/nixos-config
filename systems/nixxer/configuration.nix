{ config, pkgs, ... }:

{
  imports = [
    ./hardware.nix
    ./networking.nix
    ./disko.nix
    ../common-server.nix
    ../../modules/gpu
    ../../modules/containers/minecraft-servers.nix
    ../../modules/containers/satisfactory-servers.nix
    ../../modules/containers/jellyfin.nix
    ../../modules/containers/haproxy.nix
    ../../modules/containers/dawarich.nix
    ../../modules/vpn-wireguard
    #../../modules/kodi # State will still exist under the kodi user and in backups
    ../../modules/sound
  ];

  networking.hostName = "Nixxer";

  networking.wireless.enable = false;

  boot.swap.enable = true;
  boot.swap.offset = 1214070;

  backup.enable = true;
  backup.borgbaseId = "jgwumyk6";

  services.avahi = {
    enable = true;
    nssmdns4 = true;
    openFirewall = true;
    settings = {
      publish.disable-publishing = false;
      publish.disable-user-service-publishing = false;
      publish.publish-addresses = true;
    };
  };
  services.printing = {
    enable = true;
    listenAddresses = [ "*:631" ];
    allowFrom = [ "all" ];
    browsing = true;
    defaultShared = true;
    openFirewall = true;
  };
  
  # Zigbee2mqtt requires dialout to communicate with the zigbee transceiver
  users.users.sherex.extraGroups = ["dialout"]; # Temporary until it's stable and I've declared the container in NixOS

  # This value determines the NixOS release from which the default
  # settings for stateful data, like file locations and database versions
  # on your system were taken. It‘s perfectly fine and recommended to leave
  # this value at the release version of the first install of this system.
  # Before changing this value read the documentation for this option
  # (e.g. man configuration.nix or on https://nixos.org/nixos/options.html).
  system.stateVersion = "22.11"; # Did you read the comment?
}

