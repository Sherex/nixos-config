{ config, pkgs, lib, home-manager, ... }:

let 
  miniservePort = 8080;
  mkScript = name: let
    nixPath = ./scripts + "/${name}.nix";
    shPath = ./scripts + "/${name}.sh";
    content =
      if builtins.pathExists nixPath then
        (import nixPath) { inherit pkgs lib; }
      else if builtins.pathExists shPath then
        builtins.readFile shPath
      else
        throw "mkScript: Script '${name}.{nix,sh}' not found in ./scripts";
  in pkgs.writeShellScriptBin name content;
in
{
  # Enable bash-completion for system packages
  # https://nix-community.github.io/home-manager/options.html#opt-programs.bash.enableCompletion
  environment.pathsToLink = [ "/share/bash-completion" ];
  home-manager.users.sherex = { pkgs, ... }: {
    home.packages = with pkgs; [
      ripgrep
      fd
      bat
      miniserve
      (mkScript "kdeshare") # TODO: Should be added by the kdeconnect module using something like a global config.scripts array
    ];
    programs.bash = {
      enable = true;
      enableCompletion = true;
      historyControl = [ "ignoredups" "erasedups" ];
      initExtra = lib.mkMerge [
        "source ${pkgs.complete-alias.outPath}/bin/complete_alias"
        "complete -F _complete_alias \"\${!BASH_ALIASES[@]}\""
        # BUG: The PS1 variable is overwritten somewhere if defined in sessionVariables
        "export PS1='\\[\\033[0;32m\\]\\[\\033[0m\\033[0;32m\\]\\h:\\[\\033[0;35m\\]\\w\\[\\033[0;32m\\]\\n\\[\\033[0m\\033[0;36m\\]\\[\\033[0m\\033[0;32m\\] ▶\\[\\033[0m\\] '"
        "# Script to more easily run arbitary packages from nixpkgs"
        "# Execute 'nr -h' for more info"
        "source ${ ./scripts/nix-run-pkgs.sh }"
        "source ${ ./scripts/nix-search-pkgs.sh }"
        "mkcd() { mkdir -p \"$1\" && cd \"$1\"; }"
      ];
      shellAliases = {
        ls = "ls --color=auto";
        dyff = "diff --color=auto --side-by-side";
        diff = "diff --color=auto --side-by-side --suppress-common-lines";
        snapc = "snapper create -t single -c timeline -d";
        lsblk = "lsblk -o NAME,MAJ:MIN,RM,FSTYPE,LABEL,SIZE,FSAVAIL,RO,MOUNTPOINT,UUID";
        mpv = "mpv --hr-seek=yes";
        cat = "bat";
        find = "fd";
        dig = "echo -e \"Other cmd: dog\\n\" && dig";
        htop = "echo -e \"Other cmd: btop\\n\" && htop";
        vim = "nvim";
        v = "vim";
        serve = "${pkgs.miniserve}/bin/miniserve --port ${toString miniservePort} --upload-files --mkdir --enable-tar-gz --enable-zip --show-wget-footer ";
        snapcp = "$HOME/.config/sway/scripts.d/snapshot-pre-post.sh";
        new-project = "curl -sSL https://github.com/Sherex/ts-template/raw/main/create.sh | bash -s ";
        dragdrop = "${lib.getExe pkgs.dragon-drop}";
        hwinfo = "inxi -M -C -m -G -D -N -A -xx -c 0";

        ## Shortcuts
        ec = "$EDITOR -S /etc/nixos/Session.vim";

        ## Services mgmt
        sstart = "sudo systemctl start";
        sstatus = "sudo systemctl status";
        sstop = "sudo systemctl stop";
        srestart = "sudo systemctl restart";

        ## NixOS
        nos = "sudo nixos-rebuild --flake .# switch";
        nob = "sudo nixos-rebuild --flake .# build";

        ## Nix
        nss = "${lib.getExe pkgs.nix-search-tv} print | ${lib.getExe pkgs.fzf} --preview '${lib.getExe pkgs.nix-search-tv} preview {}' --scheme history";
      };
      sessionVariables = {
        PS1 = "\\[\\033[0;32m\\]\\[\\033[0m\\033[0;32m\\]\\h:\\[\\033[0;35m\\]\\w\\[\\033[0;32m\\]\\n\\[\\033[0m\\033[0;36m\\]\\[\\033[0m\\033[0;32m\\] ▶\\[\\033[0m\\] ";
        PROMPT_COMMAND = "history -a; history -n";
        EDITOR = "nvim";
        GUI_EDITOR = "code";
        VISUAL = "nvim";
        BROWSER = "qutebrowser";
        GTK_CSD = "0";
        QT_WAYLAND_DISABLE_WINDOWDECORATION = "1";

        ## Locations
        USERSCRIPTS_CACHE = "$HOME/.cache/userscripts";
        PROJECTS_DIRECTORY = "$HOME/documents/git-reps";
      };
    };
    programs.fzf = {
      enable = true;
      enableBashIntegration = false;
      fileWidget = {
        command = "fd --type f";
        options = [
          "--preview 'head {}'"
        ];
      };
      historyWidget.options = [
        "--sort"
        "--exact"
      ];
      changeDirWidget = {
        command = "fd --type d";
        options = [
          "--preview '${pkgs.tree}/bin/tree -C {} | head -200'"
        ];
      };
      colors = {
        "fg" = "#3dab1b";
        "fg+" = "#ff00b7";
        "info" = "#87afaf";
        "prompt" = "#d7005f";
        "pointer" = "#ff00b7";
        "marker" = "#87ff00";
        "spinner" = "#ff00b7";
        "header" = "#87afaf";
      };
      defaultCommand = "fd --type f";
      defaultOptions = [
        "--height 40%"
        "--border"
      ];
    };
    programs.atuin = {
      enable = true;
      enableBashIntegration = true;
      flags = [
        "--disable-up-arrow"
        # "--disable-ctrl-r"
      ];
      settings = {
        # https://docs.atuin.sh/configuration/config/
        auto_sync = true;
        sync_frequency = "0"; # 0 = after every command
        sync_address = "https://atuin.i-h.no";
        update_check = false;
        filter_mode = "host";
        filter_mode_shell_up_key_binding = "session";
        enter_accept = true;
        workspaces = true;
        # style = "compact";
        ## Note that these regular expressions are unanchored, i.e. if they don't start
        ## with ^ or end with $, they'll match anywhere in the command.
        history_filter = [
           # "^secret-cmd"
           # "^innocuous-cmd .*--secret=.+"
        ];
        theme = {
          name = "sherex";
        };
      };
      themes = {
        sherex = {
          theme.name = "sherex";
          colors = {
            Base       = "#3dab1b";   # green
            Important  = "#ff00b7";   # magenta / fuchsia
            Guidance   = "#87afaf";   # light slate / cadet gray
            Title      = "#d7005f";   # deep pink / crimson
            AlertInfo  = "#ff00b7";   # magenta / fuchsia
            AlertWarn  = "#87ff00";   # chartreuse / lime green
            AlertError = "#ff00b7";   # magenta / fuchsia
            Annotation = "#87afaf";   # light slate / cadet gray
          };
        };
      };
    };
  };

  networking.firewall.allowedTCPPorts = [ miniservePort ];
}

