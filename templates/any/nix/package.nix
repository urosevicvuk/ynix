{
  stdenvNoCC,
}:
# Replace with your language builder (e.g. buildGoModule, stdenv.mkDerivation, writeNuBin, etc.).
stdenvNoCC.mkDerivation {
  pname = "app";
  version = "0.1.0";

  dontUnpack = true;

  installPhase = ''
    runHook preInstall
    mkdir -p $out/bin
    cat > $out/bin/app <<'EOF'
    #!/bin/sh
    echo "Replace nix/package.nix with your project build."
    EOF
    chmod +x $out/bin/app
    runHook postInstall
  '';

  meta = {
    mainProgram = "app";
  };
}
