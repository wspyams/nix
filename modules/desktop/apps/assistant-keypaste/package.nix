{
  lib,
  stdenv,
  autoPatchelfHook,
  dpkg,
  fetchurl,
  fontconfig,
  icu,
  libGL,
  libargon2,
  libice,
  libsm,
  libx11,
  libxcursor,
  libxext,
  libxfixes,
  libxi,
  libxrandr,
  openssl,
  pcsclite,
}:
stdenv.mkDerivation (finalAttrs: {
  pname = "keypaste";
  version = "1.1.0";

  src = fetchurl {
    url = "https://dl.keypaste.com/v${finalAttrs.version}/keypaste-app-${finalAttrs.version}-linux-x64.deb";
    hash = "sha256-EWkzgAZ5chwyJSwVjiXIquQspIhiAYeLrao5TYtKkck=";
  };

  nativeBuildInputs = [
    autoPatchelfHook
    dpkg
  ];
  buildInputs = [
    fontconfig
    (lib.getLib pcsclite)
    (lib.getLib stdenv.cc.cc)
  ];
  # Loaded by name at runtime.
  appendRunpaths = [
    (lib.makeLibraryPath [
      icu
      libGL
      libargon2
      libice
      libsm
      libx11
      libxcursor
      libxext
      libxfixes
      libxi
      libxrandr
      openssl
    ])
  ];
  # Only for tracing .NET itself.
  autoPatchelfIgnoreMissingDeps = [ "liblttng-ust.so.0" ];
  dontStrip = true;

  installPhase = ''
    runHook preInstall
    mkdir -p $out/bin
    cp -r usr/lib usr/share $out/
    # Links, not wrappers: the app only takes a bridge for its own when it runs the `keypaste` beside it.
    ln -s ../lib/keypaste/keypaste ../lib/keypaste/keypaste-app $out/bin/
    runHook postInstall
  '';

  meta = {
    description = "Secrets manager on a KeePass file that asks before an AI agent gets a value";
    homepage = "https://keypaste.com";
    license = lib.licenses.agpl3Only;
    mainProgram = "keypaste";
    platforms = [ "x86_64-linux" ];
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
  };
})
