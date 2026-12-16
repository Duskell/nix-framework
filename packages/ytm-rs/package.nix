{
  lib,
  stdenv,
  rustPlatform,
  fetchFromGitHub,
  pkg-config,
  perl,
  makeWrapper,
  copyDesktopItems,
  makeDesktopItem,
  alsa-lib,
  gtk3,
  webkitgtk_4_1,
  xdotool,
  libayatana-appindicator,
  dbus,
  openssl,
  glib-networking,
  nix-update-script,
}:
rustPlatform.buildRustPackage (finalAttrs: {
  pname = "ytm-rs";
  version = "0.4.2";

  src = fetchFromGitHub {
    owner = "grapedjuice";
    repo = "ytm-rs";
    tag = "v${finalAttrs.version}";
    hash = "sha256-ZnBSaE12Nj3NeHobdBXSkumHEW3Nv8VhjLQA8FAzJ8Y=";
  };

  cargoHash = "sha256-hpvFyKI9BsP6sjRB+JhwxAEe3BB7O3q8EMK5kcIApUQ=";

  nativeBuildInputs =
    [
      pkg-config
      perl
      makeWrapper
    ]
    ++ lib.optionals (!stdenv.hostPlatform.isDarwin) [copyDesktopItems];

  buildInputs =
    [
      openssl
    ]
    ++ lib.optionals stdenv.hostPlatform.isLinux [
      alsa-lib
      gtk3
      webkitgtk_4_1
      xdotool
      libayatana-appindicator
      dbus
      glib-networking
    ];

  desktopItems = [
    (makeDesktopItem {
      name = "ytm-rs";
      exec = "ytm-rs %u";
      icon = "ytm-rs";
      desktopName = "YouTube Music (ytm-rs)";
      startupWMClass = "ytm-rs";
      categories = ["AudioVideo"];
    })
  ];

  postInstall = lib.optionalString stdenv.hostPlatform.isLinux ''
    if [ -f assets/icon.png ]; then
      install -Dm0644 assets/icon.png $out/share/icons/hicolor/512x512/apps/ytm-rs.png
    fi
  '';

  postFixup = lib.optionalString stdenv.hostPlatform.isLinux ''
    wrapProgram $out/bin/ytm-rs \
      --prefix GIO_EXTRA_MODULES : "${glib-networking}/lib/gio/modules" \
      --prefix LD_LIBRARY_PATH : "${lib.makeLibraryPath [libayatana-appindicator]}"
  '';

  passthru.updateScript = nix-update-script {};

  meta = {
    description = "Lightweight YouTube Music desktop client written in Rust";
    homepage = "https://github.com/grapedjuice/ytm-rs";
    license = lib.licenses.mit;
    maintainers = with lib.maintainers; [];
    mainProgram = "ytm-rs";
    platforms = lib.platforms.linux;
  };
})
