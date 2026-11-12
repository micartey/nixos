{
  lib,
  stdenv,
  fetchFromBitbucket,
  qt6,
  libusb1,
  pkg-config,
  copyDesktopItems,
  makeDesktopItem,
}:

stdenv.mkDerivation {
  pname = "qpocketscope";
  version = "0.1-unstable-2024-11-05";

  src = fetchFromBitbucket {
    owner = "bobbery";
    repo = "qpocketscope";
    rev = "285a6715a6522af99b85bc0bedcc340669be5ea2";
    hash = "sha256-Jj7UkF/MKfnDANj6zrHUgNc6bXEjhUuoF8ybxCE8EyM=";
  };

  patches = [ ./qpocketscope-usb.patch ];

  nativeBuildInputs = [
    qt6.qmake
    qt6.wrapQtAppsHook
    pkg-config
    copyDesktopItems
  ];

  buildInputs = [
    qt6.qtbase
    libusb1
  ];

  postPatch = ''
    substituteInPlace QPocketScope.pro \
      --replace-fail 'INCLUDEPATH +=/usr/include/libusb-1.0' 'CONFIG += link_pkgconfig' \
      --replace-fail 'LIBS += -L/usr/lib -lusb-1.0' 'PKGCONFIG += libusb-1.0'
  '';

  desktopItems = [
    (makeDesktopItem {
      name = "qpocketscope";
      desktopName = "QPocketScope";
      genericName = "Oscilloscope";
      comment = "Display waveforms and control a Hanmatek HO52S oscilloscope";
      exec = "qpocketscope";
      categories = [
        "Science"
        "Electronics"
      ];
    })
  ];

  installPhase = ''
    runHook preInstall

    install -Dm755 QPocketScope $out/bin/qpocketscope

    # Run before systemd's seat-late rules so uaccess grants the active user access.
    mkdir -p $out/lib/udev/rules.d
    cat > $out/lib/udev/rules.d/70-qpocketscope.rules <<'EOF'
    SUBSYSTEM=="usb", ENV{DEVTYPE}=="usb_device", ATTR{idVendor}=="5345", ATTR{idProduct}=="1234", TAG+="uaccess"
    EOF

    runHook postInstall
  '';

  meta = {
    description = "Waveform viewer and controller for Hanmatek HO52S oscilloscopes";
    homepage = "https://stefan.box2code.de/2024/11/05/qpocketscope/";
    license = lib.licenses.gpl3Plus;
    platforms = lib.platforms.linux;
    mainProgram = "qpocketscope";
  };
}
