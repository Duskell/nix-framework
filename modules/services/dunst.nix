{
  config,
  lib,
  pkgs,
  ...
}: let
  inherit (lib) mkIf mkEnableOption mkOption mkPackageOption types;
  cfg = config.framework.services.dunst;
  stylixEnabled = config.framework.programs.stylix.enable or false;

  themeType = types.submodule {
    options = {
      package = mkOption {
        type = types.package;
        example = lib.literalExpression "pkgs.adwaita-icon-theme";
        description = "Package providing the theme.";
      };

      name = mkOption {
        type = types.str;
        example = "Adwaita";
        description = "The name of the theme within the package.";
      };

      size = mkOption {
        type = types.str;
        default = "32x32";
        example = "16x16";
        description = "The desired icon size.";
      };
    };
  };
in {
  options.framework.services.dunst = {
    enable = mkEnableOption "the dunst notification daemon";

    package = mkPackageOption pkgs "dunst" {};

    configFile = mkOption {
      type = with types; nullOr (either str path);
      default = null;
      description = ''
        Path to the configuration file read by dunst.
        When set, dunst will be started with `-config <path>`, useful for live reloading mutable configs.
      '';
    };

    iconTheme = mkOption {
      type = themeType;
      default = {
        package = pkgs.hicolor-icon-theme;
        name = "hicolor";
        size = "32x32";
      };
      description = "Set the icon theme for notifications.";
    };

    waylandDisplay = mkOption {
      type = types.str;
      default = "";
      description = "Set the service's WAYLAND_DISPLAY environment variable.";
    };

    settings = mkOption {
      type = types.attrsOf types.anything;
      default = {};
      description = "Options set here are written directly into the dunstrc file.";
    };

    stylixTg = mkEnableOption "Enable to get targeted by stylix.";
  };

  config = mkIf cfg.enable {
    framework.programs.stylix.disabledTargets = mkIf (!cfg.stylixTg) ["dunst"];
    home-manager.users.${config.framework.primaryUser} = {
      services.dunst = {
        enable = true;
        inherit (cfg) package configFile iconTheme waylandDisplay;

        settings = let
          defaultSettings = {
            global =
              {
                # Geometry
                width = "(250, 350)";
                height = "(0, 200)";
                origin = "top-right";
                offset = "(20, 50)";
                scale = 0;
                notification_limit = 5;
                gap_size = 6;
                padding = 10;
                horizontal_padding = 12;

                # Wayland / multi-monitor behavior
                follow = "mouse";
                layer = "top";
                force_xwayland = false;

                # Visuals & progress bars
                corner_radius = 15;
                frame_width = 2;
                progress_bar = true;
                progress_bar_corner_radius = 4;

                # Modern icon resolution
                enable_recursive_icon_lookup = true;
                min_icon_size = 32;
                max_icon_size = 64;

                # Interaction
                mouse_left_click = "do_action, close_current";
                mouse_middle_click = "close_all";
                mouse_right_click = "close_current";
              }
              // lib.optionalAttrs (!stylixEnabled) {
                frame_color = "#740096";
              };

            urgency_low = {
              timeout = 4;
            };
            urgency_normal = {
              timeout = 6;
            };
            urgency_critical = {
              timeout = 0;
            };
          };
        in
          lib.recursiveUpdate defaultSettings cfg.settings;
      };

      systemd.user.services.dunst = {
        Unit = {
          PartOf = ["graphical-session.target"];
          After = ["graphical-session.target"];
        };
        Service = {
          Restart = lib.mkForce "on-failure";
          RestartSec = 2;
        };
      };
    };
  };
}
