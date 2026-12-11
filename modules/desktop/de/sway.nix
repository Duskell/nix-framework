{
  config,
  lib,
  pkgs,
  ...
}: let
  inherit
    (lib)
    mkIf
    mkOption
    mkDefault
    types
    nameValuePair
    mapAttrs'
    ;

  cfg = config.framework.desktop.sway;
  desktop = config.framework.desktop;
  primaryUser = config.framework.primaryUser;

  fwDefaults = config.framework.defaults;
in {
  options.framework.desktop.sway = {
    package = mkOption {
      type = types.package;
      default = pkgs.swayfx;
      description = "The sway package to use.";
    };

    defaultWallpaper = mkOption {
      type = types.str;
      default = "/home/${primaryUser}/.background.png";
      description = "Wallpaper to set. Ignored if stylix is enabled.";
    };

    modKey = mkOption {
      type = types.str;
      default = "Mod4";
      description = "The modifier key for sway (e.g., Mod4 for Super/Windows).";
    };

    launcher = mkOption {
      type = types.str;
      default = "vicinae open";
      description = "Default application launcher command.";
    };

    lockCommand = mkOption {
      type = types.str;
      default = "swaylock";
      description = "Command to execute for locking the screen.";
    };

    gaps = {
      inner = mkOption {
        type = types.int;
        default = 20;
        description = "Inner gaps size.";
      };
      outer = mkOption {
        type = types.int;
        default = 5;
        description = "Outer gaps size.";
      };
    };

    effects = {
      animations = {
        enable = mkOption {
          type = types.bool;
          default = true;
          description = "Enable SwayFX window open/move/resize animations.";
        };
        durationMs = mkOption {
          type = types.int;
          default = 250;
          description = "Animation duration in milliseconds (0 disables animations).";
        };
      };

      corners = {
        radius = mkOption {
          type = types.int;
          default = 12;
          description = "Window corner radius in pixels.";
        };
        smart = mkOption {
          type = types.bool;
          default = true;
          description = "Auto-disable rounded corners on single tiled windows when gaps are 0.";
        };
      };

      blur = {
        enable = mkOption {
          type = types.bool;
          default = true;
        };
        xray = mkOption {
          type = types.bool;
          default = false;
          description = "Floating windows blur the desktop wallpaper instead of windows beneath them.";
        };
        passes = mkOption {
          type = types.int;
          default = 3;
        };
        radius = mkOption {
          type = types.int;
          default = 6;
        };
        noise = mkOption {
          type = types.float;
          default = 0.02;
        };
        brightness = mkOption {
          type = types.float;
          default = 0.95;
        };
        contrast = mkOption {
          type = types.float;
          default = 1.05;
        };
        saturation = mkOption {
          type = types.float;
          default = 1.15;
          description = "Boost >1.0 gives a vibrant macOS/Acrylic frosted glass look.";
        };
      };

      shadows = {
        enable = mkOption {
          type = types.bool;
          default = true;
        };
        onCsd = mkOption {
          type = types.bool;
          default = false;
          description = "Render shadows on GTK/CSD windows.";
        };
        blurRadius = mkOption {
          type = types.int;
          default = 20;
        };
        offset = {
          x = mkOption {
            type = types.int;
            default = 0;
          };
          y = mkOption {
            type = types.int;
            default = 4;
          };
        };
        color = mkOption {
          type = types.str;
          default = "#0000007F";
        };
        inactiveColor = mkOption {
          type = types.str;
          default = "#00000044";
        };
      };

      dimming = {
        inactive = mkOption {
          type = types.float;
          default = 0.05;
          description = "Dim strength for unfocused windows (0.0 to 1.0).";
        };
        unfocusedColor = mkOption {
          type = types.str;
          default = "#000000FF";
        };
        urgentColor = mkOption {
          type = types.str;
          default = "#900000FF";
        };
      };

      layerEffects = mkOption {
        type = types.attrsOf (types.submodule {
          options = {
            blur = mkOption {
              type = types.bool;
              default = true;
            };
            xray = mkOption {
              type = types.bool;
              default = false;
            };
            ignoreTransparent = mkOption {
              type = types.bool;
              default = true;
              description = "Only blur pixels with alpha > 0 (essential for bars/notifications with transparent margins).";
            };
            shadows = mkOption {
              type = types.bool;
              default = false;
            };
            cornerRadius = mkOption {
              type = types.nullOr types.int;
              default = null;
            };
          };
        });
        default = {
          # Inspect active namespaces anytime with:
          # swaymsg -r -t get_outputs | jq '.[0].layer_shell_surfaces | .[] | .namespace'
          "notifications" = {
            blur = true;
            ignoreTransparent = true;
            shadows = true;
            cornerRadius = 12;
          };
          "vicinae" = {
            blur = true;
            ignoreTransparent = true;
            shadows = true;
            cornerRadius = 12;
          };
          "quickshell" = {
            blur = true;
            ignoreTransparent = true;
            shadows = false;
          };
        };
        description = "SwayFX layer_effects keyed by wlr-layer-shell namespace.";
      };

      windowRules = mkOption {
        type = types.listOf (types.submodule {
          options = {
            criteria = mkOption {
              type = types.str;
              example = ''app_id="kitty"'';
              description = "Sway criteria string (placed inside [...]).";
            };
            opacity = mkOption {
              type = types.nullOr types.float;
              default = null;
            };
            blur = mkOption {
              type = types.nullOr types.bool;
              default = null;
            };
            shadows = mkOption {
              type = types.nullOr types.bool;
              default = null;
            };
            dimInactive = mkOption {
              type = types.nullOr types.float;
              default = null;
            };
            saturation = mkOption {
              type = types.nullOr types.float;
              default = null;
            };
          };
        });
        default = [];
        description = "Per-window SwayFX visual overrides (e.g., translucent blurred terminals, 0.0 dim on video players).";
      };
    };

    floating = mkOption {
      type = types.listOf types.attrs;
      default = [];
      description = "Floating window classes";
    };

    enableDefaultIntegrations = mkOption {
      type = types.bool;
      default = true;
      description = "Automatically enable framework default companion services when sway is active.";
    };

    startup = mkOption {
      type = types.listOf types.attrs;
      default = [];
      description = "Custom startup commands to append to the framework defaults.";
    };

    keybinds = mkOption {
      type = types.attrs;
      default = {};
      description = "Custom keybinds overriding defaults. '$MOD' is replaced with the configured modKey.";
    };

    modes = mkOption {
      type = types.attrsOf (types.attrsOf types.str);
      default = {};
      description = "Custom sway modes.";
    };

    drmDevices = mkOption {
      type = types.nullOr types.str;
      default = null;
      example = "/dev/dri/by-path/pci-0000:00:02.0-card:/dev/dri/by-path/pci-0000:01:00.0-card";
      description = "Colon-separated DRM card paths for WLR_DRM_DEVICES on multi-GPU hosts.";
    };
  };

  config = mkIf (desktop.enable && desktop.environment == "sway") {
    programs.sway = {
      enable = true;
      package = cfg.package;
      xwayland.enable = true;
      wrapperFeatures.gtk = true;
      extraOptions = lib.optional config.framework.drivers.nvidia.enable "--unsupported-gpu";
      extraSessionCommands =
        lib.optionalString config.framework.drivers.nvidia.prime.enable ''
          export WLR_RENDERER=gles2
          export WLR_DRM_NO_MODIFIERS=1
        ''
        + lib.optionalString (cfg.drmDevices != null) ''
          export WLR_DRM_DEVICES="${cfg.drmDevices}"
        '';
    };

    services.gnome.gnome-keyring.enable = true;

    xdg.portal = {
      enable = true;
      extraPortals = with pkgs; [xdg-desktop-portal-gtk xdg-desktop-portal-wlr];
      config.sway = {
        default = lib.mkForce ["wlr" "gtk"];
        "org.freedesktop.impl.portal.FileChooser" = ["gtk"];
        "org.freedesktop.impl.portal.OpenURI" = ["gtk"];
        "org.freedesktop.impl.portal.Settings" = ["gtk"];
        "org.freedesktop.impl.portal.ScreenCast" = ["wlr"];
        "org.freedesktop.impl.portal.Screenshot" = ["wlr"];
      };
    };

    framework = mkIf cfg.enableDefaultIntegrations {
      programs = {
        vicinae.enable = mkDefault true;
      };
      services = {
        dunst.enable = mkDefault true;
        kanshi.enable = mkDefault true;
      };
    };

    security.polkit.enable = true;

    home-manager.users.${primaryUser} = {
      services.awww.enable = true;

      home.packages = with pkgs; [
        sway-contrib.grimshot
      ];

      services.swayidle = {
        enable = true;
        events = {
          before-sleep = "${cfg.lockCommand} -f";
          lock = "${cfg.lockCommand} -f";
        };
        timeouts = [
          {
            timeout = 300;
            command = "${cfg.lockCommand} -f";
          }
          {
            timeout = 600;
            command = "${cfg.package}/bin/swaymsg 'output * power off'";
            resumeCommand = "${cfg.package}/bin/swaymsg 'output * power on'";
          }
        ];
      };

      systemd.user.services.low-battery-warning = {
        Unit = {
          Description = "Low battery warning notification";
          Wants = ["graphical-session.target"];
          After = ["graphical-session.target"];
          PartOf = ["graphical-session.target"];
        };
        Install = {
          WantedBy = ["graphical-session.target"];
        };
        Service = {
          Type = "simple";
          ExecStart = "${pkgs.low-battery-warning}/bin/low-battery-warning";
          Restart = "on-failure";
          RestartSec = 1;
          TimeoutStopSec = 10;
        };
      };

      systemd.user.services.polkit-gnome-authentication-agent-1 = {
        Unit = {
          Description = "polkit-gnome-authentication-agent-1";
          Wants = ["graphical-session.target"];
          After = ["graphical-session.target"];
          PartOf = ["graphical-session.target"];
        };
        Install = {
          WantedBy = ["graphical-session.target"];
        };
        Service = {
          Type = "simple";
          ExecStart = "${pkgs.polkit_gnome}/libexec/polkit-gnome-authentication-agent-1";
          Restart = "on-failure";
          RestartSec = 1;
          TimeoutStopSec = 10;
        };
      };

      wayland.windowManager.sway = {
        package = null;
        enable = true;
        xwayland = true;
        checkConfig = false;
        systemd = {
          enable = true;
          variables = ["--all"];
        };
        config = {
          input = {
            "*" = {
              xkb_layout = "hu";
              repeat_delay = "250";
              repeat_rate = "35";
            };
            "type:touchpad" = {
              tap = "enabled";
              natural_scroll = "enabled";
              dwt = "enabled";
            };
          };
          modifier = cfg.modKey;
          bars = [];

          window = {
            border = 0;
            titlebar = false;
          };

          floating = {
            border = 0;
            titlebar = false;
            criteria = cfg.floating;
          };

          gaps = {
            inner = cfg.gaps.inner;
            outer = cfg.gaps.outer;
          };

          terminal = fwDefaults.terminal.cmd;

          keybindings = let
            processedUserBinds =
              mapAttrs' (
                name: value:
                  nameValuePair
                  (builtins.replaceStrings ["$MOD"] [cfg.modKey] name)
                  (builtins.replaceStrings ["$MOD"] [cfg.modKey] value)
              )
              cfg.keybinds;

            staticBinds = {
              "XF86AudioMute" = "exec wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle";
              "XF86AudioLowerVolume" = "exec wpctl set-volume @DEFAULT_AUDIO_SINK@ 4%-";
              "XF86AudioRaiseVolume" = "exec wpctl set-volume @DEFAULT_AUDIO_SINK@ 4%+";
              "XF86MonBrightnessDown" = "exec brightnessctl set 4%-";
              "XF86MonBrightnessUp" = "exec brightnessctl set 4%+";
              "XF86AudioMicMute" = "exec wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle";

              "${cfg.modKey}+l" = "exec ${cfg.lockCommand}";
              "Print" = "exec grimshot save area";
              "${cfg.modKey}+Print" = "exec grimshot save output";

              "${cfg.modKey}+Shift+q" = "kill";
              "${cfg.modKey}+Shift+r" = "reload";

              "${cfg.modKey}+Shift+h" = "move left";
              "${cfg.modKey}+Shift+j" = "move down";
              "${cfg.modKey}+Shift+k" = "move up";
              "${cfg.modKey}+Shift+l" = "move right";

              "${cfg.modKey}+Shift+v" = "split v";
              "${cfg.modKey}+Shift+b" = "split h";

              "${cfg.modKey}+f" = "fullscreen toggle";
              "${cfg.modKey}+s" = "layout stacking";
              "${cfg.modKey}+w" = "layout tabbed";
              "${cfg.modKey}+e" = "layout toggle split";
              "${cfg.modKey}+Shift+space" = "floating toggle";

              "${cfg.modKey}+1" = "workspace 1";
              "${cfg.modKey}+2" = "workspace 2";
              "${cfg.modKey}+3" = "workspace 3";
              "${cfg.modKey}+4" = "workspace 4";
              "${cfg.modKey}+5" = "workspace 5";
              "${cfg.modKey}+6" = "workspace 6";
              "${cfg.modKey}+7" = "workspace 7";
              "${cfg.modKey}+8" = "workspace 8";
              "${cfg.modKey}+9" = "workspace 9";
              "${cfg.modKey}+0" = "workspace 10";

              "${cfg.modKey}+Shift+1" = "move container to workspace 1";
              "${cfg.modKey}+Shift+2" = "move container to workspace 2";
              "${cfg.modKey}+Shift+3" = "move container to workspace 3";
              "${cfg.modKey}+Shift+4" = "move container to workspace 4";
              "${cfg.modKey}+Shift+5" = "move container to workspace 5";
              "${cfg.modKey}+Shift+6" = "move container to workspace 6";
              "${cfg.modKey}+Shift+7" = "move container to workspace 7";
              "${cfg.modKey}+Shift+8" = "move container to workspace 8";
              "${cfg.modKey}+Shift+9" = "move container to workspace 9";
              "${cfg.modKey}+Shift+0" = "move container to workspace 10";
            };
            dynamicBinds =
              (lib.optionalAttrs (fwDefaults.terminal != null) {"${cfg.modKey}+Return" = "exec ${fwDefaults.terminal.cmd}";})
              // (lib.optionalAttrs (fwDefaults.browser != null) {"${cfg.modKey}+b" = "exec ${fwDefaults.browser.cmd}";})
              // (lib.optionalAttrs (fwDefaults.launcher != null) {"${cfg.modKey}+space" = "exec ${fwDefaults.launcher.cmd}";});
          in
            staticBinds // dynamicBinds // processedUserBinds;

          startup =
            [
              {
                command = "awww img ${
                  if config.framework.programs.stylix.enable
                  then "${config.framework.programs.stylix.wallpaper}"
                  else cfg.defaultWallpaper
                }";
                always = true;
              }
            ]
            ++ cfg.startup;

          modes = cfg.modes;
        };

        extraConfig = let
          fx = cfg.effects;
          boolToEnable = b:
            if b
            then "enable"
            else "disable";

          renderLayerEffects = lib.concatStringsSep "\n" (
            lib.mapAttrsToList (ns: lcfg: let
              parts =
                [
                  "blur ${boolToEnable lcfg.blur}"
                  "blur_xray ${boolToEnable lcfg.xray}"
                  "blur_ignore_transparent ${boolToEnable lcfg.ignoreTransparent}"
                  "shadows ${boolToEnable lcfg.shadows}"
                ]
                ++ lib.optional (lcfg.cornerRadius != null) "corner_radius ${toString lcfg.cornerRadius}";
            in ''layer_effects "${ns}" "${lib.concatStringsSep "; " parts}"'')
            fx.layerEffects
          );

          renderWindowRules = lib.concatStringsSep "\n" (
            map (rule: let
              cmds =
                lib.optional (rule.opacity != null) "opacity ${toString rule.opacity}"
                ++ lib.optional (rule.blur != null) "blur ${boolToEnable rule.blur}"
                ++ lib.optional (rule.shadows != null) "shadows ${boolToEnable rule.shadows}"
                ++ lib.optional (rule.dimInactive != null) "dim_inactive ${toString rule.dimInactive}"
                ++ lib.optional (rule.saturation != null) "saturation ${toString rule.saturation}";
            in
              lib.optionalString (cmds != []) "for_window [${rule.criteria}] ${lib.concatStringsSep ", " cmds}")
            fx.windowRules
          );
        in ''
          # Animations (0 disables animations in SwayFX)
          animation_duration_ms ${toString (
            if fx.animations.enable
            then fx.animations.durationMs
            else 0
          )}

          # Rounded corners
          corner_radius ${toString fx.corners.radius}
          smart_corner_radius ${boolToEnable fx.corners.smart}

          # Window Blur (note: windows only show blur if they have <1.0 opacity or transparent backgrounds!)
          blur ${boolToEnable fx.blur.enable}
          blur_xray ${boolToEnable fx.blur.xray}
          blur_passes ${toString fx.blur.passes}
          blur_radius ${toString fx.blur.radius}
          blur_noise ${toString fx.blur.noise}
          blur_brightness ${toString fx.blur.brightness}
          blur_contrast ${toString fx.blur.contrast}
          blur_saturation ${toString fx.blur.saturation}

          # Shadows
          shadows ${boolToEnable fx.shadows.enable}
          shadows_on_csd ${boolToEnable fx.shadows.onCsd}
          shadow_blur_radius ${toString fx.shadows.blurRadius}
          shadow_offset ${toString fx.shadows.offset.x} ${toString fx.shadows.offset.y}
          shadow_color ${fx.shadows.color}
          shadow_inactive_color ${fx.shadows.inactiveColor}

          # Inactive window dimming
          default_dim_inactive ${toString fx.dimming.inactive}
          dim_inactive_colors.unfocused ${fx.dimming.unfocusedColor}
          dim_inactive_colors.urgent ${fx.dimming.urgentColor}

          # Layer-shell effects (bars, launchers, notifications)
          ${renderLayerEffects}

          # Per-window FX rules
          ${renderWindowRules}
        '';
      };
    };
  };
}
