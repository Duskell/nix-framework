{
  config,
  lib,
  ...
}: let
  inherit (lib) mkOption types mkIf;
  cfg = config.framework.defaults;
  desktop = config.framework.desktop;
  primaryUser = config.framework.primaryUser;

  appType = types.submodule {
    options = {
      cmd = mkOption {
        type = types.str;
        description = "Executable command line string (e.g., 'alacritty', 'vicinae open').";
      };
      desktop = mkOption {
        type = types.nullOr types.str;
        default = null;
        description = "Exact desktop entry name without '.desktop' (e.g., 'org.kde.dolphin', 'firefox').";
      };
    };
  };

  mkAppOption = description:
    mkOption {
      type = types.nullOr appType;
      default = null;
      inherit description;
    };

  # Maps a list of MIME types to an app's .desktop file,
  # returning {} if the app or its desktop entry is null.
  mkMimeMap = app: mimes:
    if app != null && app.desktop != null
    then lib.genAttrs mimes (_: ["${app.desktop}.desktop"])
    else {};

  pdfApp =
    if cfg.pdf != null && cfg.pdf.desktop != null
    then cfg.pdf
    else cfg.browser;

  defaultApps =
    (mkMimeMap cfg.terminal [
      "x-scheme-handler/ssh"
      "x-scheme-handler/telnet"
    ])
    // (mkMimeMap cfg.browser [
      "text/html"
      "application/xhtml+xml"
      "x-scheme-handler/http"
      "x-scheme-handler/https"
      "x-scheme-handler/about"
      "x-scheme-handler/unknown"
    ])
    // (mkMimeMap pdfApp [
      "application/pdf"
    ])
    // (mkMimeMap cfg.editor [
      "text/plain"
      "application/x-zerosize"
      "text/markdown"
      "application/json"
      "text/css"
      "text/javascript"
      "text/x-chdr"
      "text/x-csrc"
      "text/x-java"
      "text/x-python"
    ])
    // (mkMimeMap cfg.fileManager [
      "inode/directory"
      "x-scheme-handler/file"
    ])
    // (mkMimeMap cfg.zip [
      "application/zip"
      "application/x-tar"
      "application/x-compressed-tar"
      "application/x-bzip-compressed-tar"
      "application/x-lzma-compressed-tar"
      "application/x-xz-compressed-tar"
    ])
    // cfg.extraMimeEntries;
in {
  options.framework.defaults = {
    browser = mkAppOption "Default web browser.";
    terminal = mkAppOption "Default terminal emulator.";
    editor = mkAppOption "Default text editor.";
    fileManager = mkAppOption "Default file manager.";
    launcher = mkAppOption "Default application launcher.";
    pdf = mkAppOption "Default PDF viewer (falls back to browser).";
    zip = mkAppOption "Default archive manager.";

    extraMimeEntries = mkOption {
      type = types.attrsOf (types.either types.str (types.listOf types.str));
      default = {};
      description = "Extra manual XDG MIME application mappings.";
    };
  };

  config = {
    environment.variables = {
      XDG_DATA_HOME = "$HOME/.local/share";
      EDITOR = mkIf (cfg.editor != null) cfg.editor.cmd;
      VISUAL = mkIf (cfg.editor != null) cfg.editor.cmd;
      BROWSER = mkIf (cfg.browser != null) cfg.browser.cmd;
      TERMINAL = mkIf (cfg.terminal != null) cfg.terminal.cmd;
      FILEMANAGER = mkIf (cfg.fileManager != null) cfg.fileManager.cmd;
    };

    home-manager.users = mkIf (desktop.enable && primaryUser != null) {
      ${primaryUser} = {
        xdg.configFile."mimeapps.list".force = true;

        xdg.mimeApps = {
          enable = true;
          defaultApplications = defaultApps;
        };
      };
    };
  };
}
