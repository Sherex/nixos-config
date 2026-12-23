{
  config,
  pkgs,
  lib,
  ...
}:

let
  name = "forgejo";
  cfg = config.${name};
  forgejoCfg = config.services.forgejo;
  forgejo = lib.getExe forgejoCfg.package;
  registrationDir = "/var/lib/forgejo-runner-registration";
  firstOrVal = val:
  if builtins.isList val then
    builtins.head val
  else
    val;
in
{
  options.${name}.localRunner.enable = lib.mkEnableOption name;

  config = lib.mkIf cfg.localRunner.enable {
    # Partial source: https://github.com/felschr/nixos-config/blob/52fa1b785d8490ddffc44cec3fe0209ac36cdc3d/services/forgejo/runner.nix  config = lib.mkIf cfg.localRunner.enable {
    services.forgejo-runner.instances.local = {
      enable = true;
      settings = {
        server.connections.default.url = config.services.forgejo.settings.server.ROOT_URL;
        runner.capacity = 4;
        runnner.labels = [
          "node-latest:docker://node:26-trixie"
          "node-26-trixie:docker://node:26-trixie"
          # Shims for GH workflows
          "ubuntu-latest:docker://ghcr.io/catthehacker/ubuntu:act-latest"
          "ubuntu-24.04:docker://ghcr.io/catthehacker/ubuntu:act-24.04"
          "ubuntu-22.04:docker://ghcr.io/catthehacker/ubuntu:act-22.04"
          # Custom
          "nixos-full:docker://git.i-h.no/sherex/nixos-ci-image:full-nixos-26.05"
          # Native (Shudders...)
          # "native:host"
        ];
        container.network = "host";
      };
      secrets.server.connections.default = {
        uuid = "/run/forgejo/forgejo-runner-uuid";
        token_url = "/run/forgejo/forgejo-runner-token";
      };
      hostPackages = with pkgs; [
        # default
        bash
        coreutils
        curl
        gawk
        gitMinimal
        gnused
        nodejs
        wget

        nix
      ];
    };

    nix.settings.allowed-users = [ "forgejo-runner-local" ];
    nix.settings.trusted-users = [ "forgejo-runner-local" ];

    # Offline registration: keep one stable uuid/secret pair across restarts.
    # forgejo-cli actions register is idempotent for the same secret.
    systemd.services.forgejo = {
      # postStart runs as the forgejo user under ProtectSystem=strict, so it
      # cannot create the directory itself; systemd owns creation and chown.
      serviceConfig = {
        StateDirectory = "forgejo-runner-registration";
        StateDirectoryMode = "0700";
      };
      postStart = lib.mkBefore ''
        set -eu
        ${pkgs.bash}/bin/bash -c '(while ! ${pkgs.netcat-openbsd}/bin/nc -z -U ${forgejoCfg.settings.server.HTTP_ADDR}; do echo "Waiting for unix ${forgejoCfg.settings.server.HTTP_ADDR} to open..."; sleep 2; done); sleep 2'
        if [ ! -s ${registrationDir}/secret ]; then
          ${forgejo} forgejo-cli actions generate-secret > ${registrationDir}/secret
          ${pkgs.coreutils}/bin/chmod 0600 ${registrationDir}/secret
        fi
        ${forgejo} forgejo-cli actions register \
          --secret-file ${registrationDir}/secret \
          --name ${lib.escapeShellArg config.networking.hostName} > ${registrationDir}/uuid.tmp
        # Only replace the stable uuid once registration succeeded.
        ${pkgs.coreutils}/bin/mv -f ${registrationDir}/uuid.tmp ${registrationDir}/uuid
        ${pkgs.coreutils}/bin/install -m 0600 ${registrationDir}/secret /run/forgejo/forgejo-runner-token
        ${pkgs.coreutils}/bin/install -m 0600 ${registrationDir}/uuid /run/forgejo/forgejo-runner-uuid
      '';
    };

    systemd.services."forgejo-runner-local" = {
      wants = [ "forgejo.service" ];
      after = [ "forgejo.service" ];
    };

    environment.persistence."/persistent/safe" = {
      directories = [
        # Expects service to use DynamicUser
        {
          directory = "/var/lib/private/${firstOrVal config.systemd.services.forgejo-runner-local.serviceConfig.StateDirectory}";
          user = "nobody";
          group = "nogroup";
          mode = "u=rwx,g=,o=";
        }
      ];
    };
    assertions = [
      {
        assertion = !!config.systemd.services.forgejo-runner-local.serviceConfig.DynamicUser;
        message = "Current persistance directory configuration for Forgejo Actions Runner expects forgejo-runner-local DynamicUser service setting to be enabled";
      }
    ];
  };
}
