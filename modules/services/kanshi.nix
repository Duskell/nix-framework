{
  config,
  lib,
  pkgs,
  ...
}: let
  inherit (lib) mkEnableOption mkOption mkIf types;

  cfg = config.framework.services.kanshi;
  primaryUser = config.framework.primaryUser;

  outputSubmodule = types.submodule {
    options = {
      criteria = mkOption {
        type = types.str;
        example = "eDP-1";
        description = ''Output name ("DP-1"), full description ("Dell Inc. DELL U2723QE ..."), or "*".'';
      };
      alias = mkOption {
        type = types.nullOr types.str;
        default = null;
        description = ''Optional alias (e.g., "$internal") for reuse across profiles.'';
      };
      status = mkOption {
        type = types.nullOr (types.enum ["enable" "disable"]);
        default = "enable";
      };
      mode = mkOption {
        type = types.nullOr types.str;
        default = null;
        example = "2560x1440@144Hz";
      };
      position = mkOption {
        type = types.nullOr types.str;
        default = null;
        example = "0,0";
      };
      scale = mkOption {
        type = types.nullOr types.float;
        default = null;
        example = 1.25;
      };
      transform = mkOption {
        type = types.nullOr (types.enum [
          "normal"
          "90"
          "180"
          "270"
          "flipped"
          "flipped-90"
          "flipped-180"
          "flipped-270"
        ]);
        default = null;
      };
      adaptiveSync = mkOption {
        type = types.nullOr types.bool;
        default = null;
        description = "Enable Variable Refresh Rate (VRR / FreeSync).";
      };
    };
  };

  profileSubmodule = types.submodule {
    options = {
      outputs = mkOption {
        type = types.listOf outputSubmodule;
        default = [];
        description = "Outputs that must all be connected for this profile to match.";
      };
      exec = mkOption {
        type = types.listOf types.str;
        default = [];
        description = "Commands to run when this profile activates.";
      };
    };
  };

  cleanAttrs = attrs: lib.filterAttrs (_: v: v != null) attrs;
in {
  options.framework.services.kanshi = {
    enable = mkEnableOption "kanshi dynamic Wayland display configuration";

    systemdTarget = mkOption {
      type = types.str;
      default = "graphical-session.target";
      description = "Systemd user target that starts/stops kanshi (compositor-agnostic).";
    };

    defaultExec = mkOption {
      type = types.listOf types.str;
      default = [];
      example = ["notify-send 'Display Profile Applied'"];
      description = "Commands appended to every profile's exec list (e.g., refreshing wallpaper/bars).";
    };

    outputDefaults = mkOption {
      type = types.listOf outputSubmodule;
      default = [];
      description = "Standalone global `output` blocks (useful for defining aliases or default scales).";
    };

    profiles = mkOption {
      type = types.attrsOf profileSubmodule;
      default = {};
      description = ''
        Named kanshi profiles. If left empty, a safe wildcard fallback profile is generated
        so kanshi starts cleanly on any machine.
      '';
    };

    extraConfig = mkOption {
      type = types.lines;
      default = "";
      description = "Raw lines appended to ~/.config/kanshi/config.";
    };
  };

  config = mkIf cfg.enable {
    home-manager.users.${primaryUser} = {
      # Handy CLI tool (`kanshictl reload` / `kanshictl switch <profile>`) is included in pkgs.kanshi
      services.kanshi = {
        enable = true;
        systemdTarget = cfg.systemdTarget;
        extraConfig = cfg.extraConfig;

        settings = let
          globalOutputs = map (o: {output = cleanAttrs o;}) cfg.outputDefaults;

          userProfiles =
            lib.mapAttrsToList (name: pcfg: {
              profile = {
                inherit name;
                outputs = map cleanAttrs pcfg.outputs;
                exec = pcfg.exec ++ cfg.defaultExec;
              };
            })
            cfg.profiles;

          fallbackProfile = [
            {
              profile = {
                name = "default-auto";
                outputs = [
                  {
                    criteria = "*";
                    status = "enable";
                  }
                ];
                exec = cfg.defaultExec;
              };
            }
          ];
        in
          globalOutputs
          ++ (
            if userProfiles != []
            then userProfiles
            else fallbackProfile
          );
      };

      # Make the systemd unit resilient & strictly scoped to active Wayland sessions:
      # Won't degrade `systemctl --user` on TTY/SSH logins or compositor exits.
      systemd.user.services.kanshi = {
        Unit = {
          ConditionEnvironment = "WAYLAND_DISPLAY";
          PartOf = [cfg.systemdTarget];
          After = [cfg.systemdTarget];
        };
        Service = {
          Restart = lib.mkForce "on-failure";
          RestartSec = 2;
        };
      };
    };
  };
}
