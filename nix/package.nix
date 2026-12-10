{ lib
, rustPlatform
, pkg-config
, wayland
, wayland-protocols
, seatd
, libdisplay-info
  # libdisplay-info-sys caps the native library below 0.4; older channels that
  # ship 0.3 as `libdisplay-info` have no `_0_3` attr.
, libdisplay-info_0_3 ? libdisplay-info
, libinput
, libgbm
, libxkbcommon
, libdrm
, systemd
, libglvnd
, libx11
, libxcursor
, libxrandr
, libxi
, libxcb
}:

let
  runtimeLibs = [
    wayland
    seatd # libseat
    libdisplay-info_0_3
    libinput
    libgbm
    libxkbcommon
    libdrm
    systemd # libudev
    libglvnd
    libx11
    libxcursor
    libxrandr
    libxi
    libxcb
  ];
in
rustPlatform.buildRustPackage {
  pname = "xcywm";
  version = (builtins.fromTOML (builtins.readFile ../Cargo.toml)).package.version;

  src = lib.cleanSourceWith {
    src = ../.;
    filter = path: type:
      let baseName = builtins.baseNameOf path;
      in baseName != "target" && baseName != ".git" && baseName != ".direnv";
  };

  cargoLock = {
    lockFile = ../Cargo.lock;
    allowBuiltinFetchGit = true;
  };

  # Running the suite is CI's job — don't make every user's rebuild pay for it.
  doCheck = false;

  nativeBuildInputs = [ pkg-config ];
  buildInputs = [ wayland-protocols ] ++ runtimeLibs;

  # Make sure the binary can find shared libraries at runtime
  postFixup = ''
    patchelf --add-rpath "${lib.makeLibraryPath runtimeLibs}" $out/bin/xcywm
  '';

  postInstall = ''
    install -Dm755 resources/xcywm-session $out/bin/xcywm-session
    install -Dm644 resources/xcywm.desktop $out/share/wayland-sessions/xcywm.desktop
    install -Dm644 resources/xcywm-portals.conf $out/share/xdg-desktop-portal/xcywm-portals.conf
    install -Dm644 resources/xcywm.service $out/lib/systemd/user/xcywm.service
    install -Dm644 resources/xcywm-shutdown.target $out/lib/systemd/user/xcywm-shutdown.target
    install -Dm644 config.reference.toml $out/etc/xcywm/config.reference.toml
    (cd extras/wallpapers; for f in *.glsl */*.glsl; do install -Dm644 "$f" "$out/share/xcywm/wallpapers/$f"; done)

    substituteInPlace $out/share/wayland-sessions/xcywm.desktop --replace-fail "Exec=xcywm-session" "Exec=$out/bin/xcywm-session"

    substituteInPlace $out/lib/systemd/user/xcywm.service --replace-fail "ExecStart=xcywm" "ExecStart=$out/bin/xcywm"
  '';

  passthru = {
    providedSessions = [ "xcywm" ];
    inherit runtimeLibs;
  };

  meta = with lib; {
    description = "A trackpad-first infinite canvas Wayland compositor";
    license = licenses.gpl3Plus;
    platforms = [ "x86_64-linux" "aarch64-linux" ];
    mainProgram = "xcywm";
  };
}
