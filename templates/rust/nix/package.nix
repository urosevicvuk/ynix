{
  craneLib,
  pkg-config,
  cargoArtifacts ? null,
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

  deps = if cargoArtifacts != null then cargoArtifacts else craneLib.buildDepsOnly commonArgs;
in
craneLib.buildPackage (
  commonArgs
  // {
    cargoArtifacts = deps;

    passthru = {
      inherit commonArgs;
      cargoArtifacts = deps;
    };

    meta = {
      mainProgram = meta.pname;
    };
  }
)
