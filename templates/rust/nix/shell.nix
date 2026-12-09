{
  pkgs,
  rustToolchain,
  treefmt,
  extraNativeBuildInputs ? [ ],
  extraBuildInputs ? [ ],
}:
let
  targetEnv = pkgs.stdenv.hostPlatform.rust.cargoEnvVarTarget;
  moldLinker = pkgs.writeShellScript "rust-linker-mold" ''
    exec ${pkgs.clang}/bin/clang -fuse-ld=${pkgs.mold}/bin/mold "$@"
  '';
in
pkgs.mkShell {
  nativeBuildInputs =
    (with pkgs; [
      rustToolchain
      bacon
      cargo-deny
      cargo-expand
      cargo-nextest
      clang
      just
      mold
      nushell
      pkg-config
      sccache
      taplo
      treefmt
    ])
    ++ extraNativeBuildInputs;

  buildInputs = extraBuildInputs;

  env = {
    CARGO_NET_GIT_FETCH_WITH_CLI = "true";
    RUSTC_WRAPPER = "${pkgs.sccache}/bin/sccache";
    RUST_BACKTRACE = "1";
    RUST_SRC_PATH = "${rustToolchain}/lib/rustlib/src/rust/library";
    "CARGO_TARGET_${targetEnv}_LINKER" = "${moldLinker}";
  };
}
