{
  pkgs,
  lib,
  inputs,
  ...
}:
{
  languages.rust = {
    enable = true;
    channel = lib.mkDefault (if inputs ? rust-overlay then "stable" else "nixpkgs");
    components = lib.mkDefault [
      "rustc"
      "cargo"
      "clippy"
      "rustfmt"
      "rust-analyzer"
      "rust-src"
    ];
    # Fast drop-in linker by default; switch to `-P wild` to try the Rust `wild` linker.
    mold.enable = lib.mkDefault true;
  };

  packages = with pkgs; [
    bacon
    cargo-deny
    cargo-expand
    cargo-nextest
    pkg-config
    sccache
  ];

  env = {
    RUSTC_WRAPPER = lib.mkDefault "${pkgs.sccache}/bin/sccache";
    RUST_BACKTRACE = lib.mkDefault "1";
  };

  treefmt.config.programs.rustfmt.enable = true;

  # Opt-in profiles: `devenv shell -P nightly` or `devenv shell -P wild`
  profiles = {
    nightly.module = {
      languages.rust.channel = lib.mkForce "nightly";
    };

    wild.module = {
      languages.rust.mold.enable = lib.mkForce false;
      packages = [
        pkgs.clang
        pkgs.wild
      ];
      env = {
        CARGO_TARGET_X86_64_UNKNOWN_LINUX_GNU_LINKER = lib.mkForce "${pkgs.clang}/bin/clang";
        RUSTFLAGS = lib.mkForce "-C link-arg=--ld-path=${pkgs.wild}/bin/wild";
      };
    };
  };

  tasks = {
    "rust:check" = {
      package = pkgs.nushell;
      description = "Fast cargo check across all targets";
      execIfModified = [
        "Cargo.toml"
        "Cargo.lock"
        "src/**/*.rs"
        "crates/**/*.rs"
      ];
      exec = ''
        if ("Cargo.toml" | path exists) {
          cargo check --all-targets
        }
      '';
    };

    "rust:lint" = {
      package = pkgs.nushell;
      description = "Clippy with warnings denied";
      before = [ "ci:all" ];
      exec = ''
        if ("Cargo.toml" | path exists) {
          cargo clippy --all-targets -- -D warnings
        }
      '';
    };

    "rust:test" = {
      package = pkgs.nushell;
      description = "Run unit/integration tests via nextest and doc-tests (for lib crates)";
      before = [ "ci:all" ];
      exec = ''
        if ("Cargo.toml" | path exists) {
          cargo nextest run --no-tests=pass
          let has_lib = (
            cargo metadata --no-deps --format-version 1
            | from json
            | get packages
            | each { $in.targets }
            | flatten
            | any { $in.kind | any { $in == "lib" or $in == "proc-macro" } }
          )
          if $has_lib {
            cargo test --doc
          }
        }
      '';
    };

    "rust:audit" = {
      package = pkgs.nushell;
      description = "Audit advisories, licenses, and bans via cargo-deny (when deny.toml exists)";
      before = [ "ci:all" ];
      exec = ''
        if ("deny.toml" | path exists) {
          cargo deny check
        }
      '';
    };

    "rust:build" = {
      package = pkgs.nushell;
      description = "Build release artifacts";
      exec = "cargo build --release";
    };
  };

  scripts.nuke-target = {
    package = pkgs.nushell;
    description = "Remove target/ and report reclaimed space";
    exec = ''
      if ("target" | path exists) {
        let size = (du target | get 0.apparent)
        rm -rf target
        print $"Removed target/ ($size)"
      } else {
        print "No target/ directory found."
      }
    '';
  };
}
