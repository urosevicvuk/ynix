{
  lib,
  callPackage,
  python,
  pyproject-nix,
  uv2nix,
  pyproject-build-systems,
}:
let
  pyproject = lib.importTOML ../pyproject.toml;
  pname = pyproject.project.name;

  workspace = uv2nix.lib.workspace.loadWorkspace { workspaceRoot = ../.; };
  overlay = workspace.mkPyprojectOverlay { sourcePreference = "wheel"; };
  editableOverlay = workspace.mkEditablePyprojectOverlay { root = "$REPO_ROOT"; };

  pythonSet = (callPackage pyproject-nix.build.packages { inherit python; }).overrideScope (
    lib.composeManyExtensions [
      pyproject-build-systems.overlays.wheel
      overlay
    ]
  );

  editablePythonSet = pythonSet.overrideScope editableOverlay;

  venv = pythonSet.mkVirtualEnv "${pname}-env" workspace.deps.default;
  devVenv = pythonSet.mkVirtualEnv "${pname}-dev-env" workspace.deps.all;
  editableVenv = editablePythonSet.mkVirtualEnv "${pname}-dev-env" workspace.deps.all;

  util = callPackage pyproject-nix.build.util { };

  fs = lib.fileset;
  src = fs.toSource {
    root = ../.;
    fileset = fs.unions [
      ../pyproject.toml
      (fs.maybeMissing ../src)
      (fs.maybeMissing ../tests)
    ];
  };

  app = util.mkApplication {
    inherit venv;
    package = pythonSet.${pname};
  };
in
app.overrideAttrs (old: {
  passthru = (old.passthru or { }) // {
    inherit src devVenv editableVenv;
  };
})
