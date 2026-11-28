{
  config,
  lib,
  pkgs,
  ...
}: let
  inherit (lib) mkEnableOption mkOption mkIf mkDefault types;
  cfg = config.framework.programs.vicinae;
  primaryUser = config.framework.primaryUser;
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
      description = "Write declarative settings to home-manager.json via VICINAE_OVERRIDES so settings.json stays writable.";
    };

    useLayerShell = mkOption {
      type = types.bool;
      default = true;
      description = "Enable Wayland wlr-layer-shell in Vicinae settings.";
    };

    systemd = {
      enable = mkOption {
        type = types.bool;
        default = true;
      };
      autoStart = mkOption {
        type = types.bool;
        default = true;
      };
      target = mkOption {
        type = types.str;
        default = "graphical-session.target";
      };
    };

    settings = mkOption {
      type = types.attrs;
      default = {};
      description = "Declarative Vicinae settings.";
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
        systemd = {
          enable = cfg.systemd.enable;
          autoStart = cfg.systemd.autoStart;
          target = cfg.systemd.target;
        };
        settings =
          lib.recursiveUpdate
          (lib.optionalAttrs cfg.useLayerShell {
            launcher_window.layer_shell.enabled = true;
          })
          cfg.settings;
      };
    };
  };
}
