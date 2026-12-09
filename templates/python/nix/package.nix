{ pkgs }:
let
  pyproject = pkgs.lib.importTOML ../pyproject.toml;
  pname = pyproject.project.name;
  version = pyproject.project.version;
in
pkgs.python3Packages.buildPythonApplication {
  inherit pname version;
  pyproject = true;
  src = ../.;

  build-system = with pkgs.python3Packages; [
    uv-build
    hatchling
  ];

  # Avoid minor version skew between nixpkgs' uv CLI and python3Packages.uv-build.
  pypaBuildFlags = [ "--skip-dependency-check" ];

  # Add runtime Python dependencies from pkgs.python3Packages here.
  dependencies = [ ];

  nativeCheckInputs = with pkgs.python3Packages; [ pytestCheckHook ];
  doCheck = builtins.pathExists ../tests;

  meta.mainProgram = pname;
}
