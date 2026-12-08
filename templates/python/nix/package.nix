{
  lib,
  python3,
  python3Packages,
}:
let
  pyproject = lib.importTOML ../pyproject.toml;
  pname = pyproject.project.name or "app";
  version = pyproject.project.version or "0.1.0";

  fs = lib.fileset;
  src = fs.toSource {
    root = ../.;
    fileset = fs.unions [
      ../pyproject.toml
      (fs.maybeMissing ../README.md)
      (fs.maybeMissing ../src)
      (fs.maybeMissing ../tests)
    ];
  };

  # Mirror runtime deps from pyproject.toml here (or switch to uv2nix for heavy PyPI stacks).
  dependencies = [ ];

  pythonEnv = python3.withPackages (_: dependencies);
in
python3Packages.buildPythonApplication {
  inherit
    pname
    version
    src
    dependencies
    ;
  pyproject = true;

  build-system = with python3Packages; [
    uv-build
    hatchling
  ];

  # Avoid minor version skew between nixpkgs' uv CLI and python3Packages.uv-build.
  pypaBuildFlags = [ "--skip-dependency-check" ];

  nativeCheckInputs = with python3Packages; [ pytestCheckHook ];
  doCheck = builtins.pathExists ../tests;

  passthru = {
    inherit src pythonEnv;
  };

  meta = {
    mainProgram = pname;
  };
}
