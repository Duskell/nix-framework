{
  config,
  lib,
  pkgs,
  ...
}: let
  inherit (lib) mkEnableOption mkOption mkIf mkDefault types;
  cfg = config.framework.programs.vicinae;
  primaryUser = config.framework.primaryUser;
  graphicalTarget = "graphical-session.target";
in {
  options.framework.programs.vicinae = {
    enable = mkEnableOption "install vicinae";

    default = mkEnableOption "Add vicinae as the default launcher" // {default = true;};

    package = mkOption {
      type = types.package;
      default = pkgs.vicinae;
      description = "The vicinae package to use.";
    };

    mutableSettings = mkOption {
      type = types.bool;
      default = true;
      description = ''
        Write Home Manager settings to home-manager.json instead of locking down
        settings.json, allowing GUI settings and provider preferences to persist.
      '';
    };

    useLayerShell = mkOption {
      type = types.bool;
      default = true;
      description = "Run vicinae with USE_LAYER_SHELL=1 for Wayland layer-shell integration.";
    };

    systemd = {
      enable = mkOption {
        type = types.bool;
        default = true;
        description = "Manage the vicinae background daemon via a systemd user service.";
      };

      autoStart = mkOption {
        type = types.bool;
        default = true;
        description = "Automatically start the vicinae systemd service with the graphical session.";
      };
    };

    settings = mkOption {
      type = types.attrs;
      default = {};
      example = {
        theme = {
          name = "vicinae-dark";
        };
      };
      description = "Declarative Vicinae settings merged via Home Manager.";
    };
  };

  config = mkIf cfg.enable {
    framework.defaults.launcher = mkIf cfg.default {
      cmd = mkDefault "vicinae toggle";
      desktop = mkDefault null;
    };

    home-manager.users.${primaryUser} = {
      programs.vicinae = {
        enable = true;
        package = cfg.package;
        mutableSettings = cfg.mutableSettings;
        settings = cfg.settings;
        systemd = {
          enable = cfg.systemd.enable;
          autoStart = cfg.systemd.autoStart;
          environment = lib.optionalAttrs cfg.useLayerShell {
            USE_LAYER_SHELL = "1";
          };
        };
      };

      systemd.user.services.vicinae = mkIf cfg.systemd.enable {
        Unit = {
          ConditionEnvironment = "WAYLAND_DISPLAY";
          PartOf = [graphicalTarget];
          After = [graphicalTarget];
        };
        Service = {
          Restart = lib.mkForce "on-failure";
          RestartSec = 2;
        };
      };
    };
  };
}
