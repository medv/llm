{ pkgs }:
pkgs.stdenv.mkDerivation {
  pname = "llama-cpp";
  version = "b13520";

  src = pkgs.fetchurl {
    url = "https://github.com/ggml-org/llama.cpp/releases/download/b13520/llama-b13520-bin-macos-arm64.tar.gz";
    hash = "sha256-XqYBhpNovZqCbH1vVvd1z81x1dda4J+F5m0Edn3kRco=";
  };

  sourceRoot = "llama-b13520";

  installPhase = ''
    runHook preInstall
    mkdir -p $out
    cp -r . $out/
    runHook postInstall
  '';

  meta = {
    description = "prebuilt llama.cpp macOS arm64 binaries; qwen4exp (--ple shards, draft-mtp) needs b13520+";
    platforms = [ "aarch64-darwin" ];
  };
}
