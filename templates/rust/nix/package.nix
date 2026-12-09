{
  craneLib,
  pkg-config,
}:
let
  src = craneLib.cleanCargoSource ../.;
  meta = craneLib.crateNameFromCargoToml { cargoToml = ../Cargo.toml; };

  commonArgs = {
    inherit src;
    inherit (meta) pname version;
    strictDeps = true;

    # Build-time tools (e.g. pkg-config, protobuf)
    nativeBuildInputs = [ pkg-config ];

    # Native runtime libraries (e.g. openssl, sqlite)
    buildInputs = [ ];
  };

  cargoArtifacts = craneLib.buildDepsOnly commonArgs;
in
craneLib.buildPackage (
  commonArgs
  // {
    inherit cargoArtifacts;
    passthru = {
      inherit commonArgs cargoArtifacts;
    };
    meta.mainProgram = meta.pname;
  }
)
