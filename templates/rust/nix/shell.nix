{
  lib,
  stdenv,
  mkShell,
  writeShellScript,
  rustToolchain,
  bacon,
  cargo-deny,
  cargo-expand,
  cargo-nextest,
  clang,
  just,
  mold,
  nushell,
  pkg-config,
  sccache,
  taplo,
  wild,
  treefmt ? null,
  extraNativeBuildInputs ? [ ],
  extraBuildInputs ? [ ],
  useWild ? false,
}:
let
  targetEnv = stdenv.hostPlatform.rust.cargoEnvVarTarget;

  linkerWrapper =
    if useWild then
      writeShellScript "rust-linker-wild" ''
        exec ${clang}/bin/clang --ld-path=${wild}/bin/wild "$@"
      ''
    else
      writeShellScript "rust-linker-mold" ''
        exec ${clang}/bin/clang -fuse-ld=${mold}/bin/mold "$@"
      '';
in
mkShell {
  strictDeps = true;

  nativeBuildInputs = [
    rustToolchain
    bacon
    cargo-deny
    cargo-expand
    cargo-nextest
    just
    nushell
    pkg-config
    sccache
    taplo
  ]
  ++ lib.optional (treefmt != null) treefmt
  ++ lib.optionals stdenv.hostPlatform.isLinux [
    clang
    (if useWild then wild else mold)
  ]
  ++ extraNativeBuildInputs;

  buildInputs = extraBuildInputs;

  env = {
    CARGO_NET_GIT_FETCH_WITH_CLI = "true";
    RUSTC_WRAPPER = "${sccache}/bin/sccache";
    RUST_BACKTRACE = "1";
    RUST_SRC_PATH = "${rustToolchain}/lib/rustlib/src/rust/library";
  }
  // lib.optionalAttrs stdenv.hostPlatform.isLinux {
    "CARGO_TARGET_${targetEnv}_LINKER" = "${linkerWrapper}";
  };
}
