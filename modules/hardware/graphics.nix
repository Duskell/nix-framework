{
  config,
  lib,
  pkgs,
  framework,
  ...
}: let
  inherit (lib) mkIf mkMerge;
  inherit (framework.lib) gpus;
  cfg = config.framework.hardware.graphics;

  primaryGPU = gpus.cardByName cfg.card;
  integratedGPU = gpus.cardByName cfg.igpu;
in {
  options.framework.hardware.graphics = {
    enable = lib.mkEnableOption "enable graphics stack";
    card = lib.mkOption {
      type = lib.types.nullOr (lib.types.enum (builtins.attrNames gpus.cards));
      default = null;
      description = "the main graphics card installed in the system";
    };
    igpu = lib.mkOption {
      type = lib.types.nullOr (lib.types.enum (builtins.attrNames gpus.cards));
      default = null;
      description = "optional integrated graphics card for hardware acceleration";
    };
    vulkan = lib.mkEnableOption "Enable Vulkan tools and validation layers";
    xserver = lib.mkEnableOption "Enable for X11";
  };

  config = mkIf cfg.enable (mkMerge [
    {
      hardware.graphics = {
        enable = true;
        enable32Bit = true;
      };

      services.xserver.enable = cfg.xserver;
      services.xserver.xkb = {
        layout = "hu";
        variant = "standard";
      };
      console.useXkbConfig = true;

      # Make wlroots / Sway inherit the Hungarian XKB layout automatically:
      environment.sessionVariables = {
        XKB_DEFAULT_LAYOUT = config.services.xserver.xkb.layout;
        XKB_DEFAULT_VARIANT = config.services.xserver.xkb.variant;
      };

      xdg.portal.enable = true;
    }

    # Enable NVIDIA drivers.
    (mkIf (gpus.isNvidia primaryGPU) {
      framework.drivers.nvidia.enable = true;
    })

    # Clean Wayland VA-API setup without X11 VDPAU wrappers:
    (mkIf (integratedGPU != null && integratedGPU.vendor == gpus.vendors.intel) {
      hardware.graphics.extraPackages = with pkgs; [
        intel-media-driver # VA-API (iHD) for Broadwell+ including Coffee Lake UHD 630
      ];
      hardware.graphics.extraPackages32 = with pkgs.driversi686Linux; [
        intel-media-driver
      ];
      # Force browsers/mpv on Wayland to decode video on the Intel iGPU:
      environment.sessionVariables.LIBVA_DRIVER_NAME = "iHD";
    })

    # Enable Vulkan tools (in PATH) and validation layers (in graphics driver path).
    (mkIf cfg.vulkan {
      environment.systemPackages = with pkgs; [
        vulkan-tools
      ];
      hardware.graphics.extraPackages = with pkgs; [
        vulkan-validation-layers
      ];
    })
  ]);
}
