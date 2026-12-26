{
  lib,
  stdenv,
  fetchurl,
  autoPatchelfHook,
}:

# The prebuilt pieces that https://pi.dev/roam/install.sh downloads. To update, take
# the build, file names and hashes from
# https://dl.earendil.com/pi-roam/stable/manifest.json
let
  build = "202612211633";
  piEnvVersion = "1.10.0-build.${build}";
  nodeFile = "node-v26.15.1-esbuild-0.28.2-linux-x64-atomic-5d56a4356945d72d0279f4c3.tar.gz";

  piece =
    name: sha256:
    fetchurl {
      url = "https://dl.earendil.com/pi-roam/stable/files/${name}";
      inherit sha256;
    };

  app = piece "pi-roam-${build}.tar.gz" "2cdf2cf46eb96694ec51419f9534ada349438ea649ede76ee091a9e57dd31c22";

  node = piece nodeFile "5d56a4356945d72d0279f4c3639103a393dd7d19750bddb0033239e29a54c8bf";

  # All systems, because the server installs pi-env on the machines it connects to.
  piEnv = lib.mapAttrsToList (system: piece "pi-env-${piEnvVersion}-${system}.tar.gz") {
    android-arm64 = "80e5a7d4d08777ca7a4767cf54c12bfe10d8c49c0b14961999411ad5692dabdf";
    android-x64 = "a9c610b47a41695b7388c5a11cbf8a5deab05afab513d951b6523f0b9201a1ad";
    darwin-arm64 = "682ea11d6e799d389d706edb47d33636fdc820f2334cc593247db7b533fc8458";
    darwin-x64 = "5a67de996022a608f9e6e4fdc2cc8348ea4682da6af1a00e18bc8857f29d091f";
    linux-arm64 = "3765ea2b809c84727bfda0be1ffa6889f84796537063ed48994096a83bbd596d";
    linux-x64 = "e2b0001a9c69326fdc62dcfbbf41bd8147928091185263be1d7495d945791b5b";
    windows-arm64 = "6391468eaeaa80863f087578669726471b7fdfddb2e33b2a1e7fc74db9019922";
    windows-x64 = "1e5808d73a6bf99775b715bd643c275f6e71eaab9713eb28573d29728b14e3fd";
  };
in
stdenv.mkDerivation {
  pname = "pi-roam";
  version = piEnvVersion;

  dontUnpack = true;
  nativeBuildInputs = [ autoPatchelfHook ];
  # For node: libstdc++, libgcc_s and libatomic.
  buildInputs = [ stdenv.cc.cc.lib ];

  # pi-env is copied to other machines, so leave the binaries as shipped.
  dontStrip = true;
  dontPatchELF = true;

  installPhase = ''
    runHook preInstall

    root=$out/lib/pi-roam
    mkdir -p $root/node $root/pi-env $out/bin
    tar -xzf ${app} -C $root
    tar -xzf ${node} -C $root/node
    for archive in ${toString piEnv}; do
      tar -xzf $archive -C $root/pi-env
    done
    ln -s $root/bin/pi-roam $out/bin/pi-roam

    runHook postInstall
  '';

  doInstallCheck = true;
  installCheckPhase = ''
    runHook preInstallCheck
    $out/lib/pi-roam/node/bin/node --version
    runHook postInstallCheck
  '';

  meta = {
    description = "Shared space to craft software with Pi, run as a local server";
    homepage = "https://pi.dev/roam";
    license = lib.licenses.mit;
    mainProgram = "pi-roam";
    platforms = [ "x86_64-linux" ];
    sourceProvenance = with lib.sourceTypes; [
      binaryBytecode
      binaryNativeCode
    ];
  };
}
