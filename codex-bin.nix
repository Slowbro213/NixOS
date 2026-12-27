{ stdenv, fetchurl }:

stdenv.mkDerivation rec {
  pname = "codex";
  version = "0.177.4";

  src = fetchurl {
    url = "https://github.com/openai/codex/releases/download/rust-v${version}/codex-package-x86_64-unknown-linux-musl.tar.gz";
    hash = "sha256-VyPFHHFTLtSxT4QqE3ixZi7IkxZGE/Y5qmGmvbEySOk=";
  };

  sourceRoot = ".";
  dontConfigure = true;
  dontBuild = true;
  dontFixup = true; # static binaries, leave them untouched

  installPhase = ''
    mkdir -p $out
    cp -r bin codex-* $out/
  '';
}
