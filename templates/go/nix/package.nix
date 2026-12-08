{
  lib,
  stdenv,
  buildGoModule,
}:
let
  goMod = builtins.readFile ../go.mod;
  modMatch = builtins.match ".*module[[:space:]]+([^\n[:space:]]+).*" goMod;
  pname = if modMatch != null then baseNameOf (builtins.head modMatch) else "app";

  fs = lib.fileset;
  src = fs.toSource {
    root = ../.;
    fileset = fs.unions [
      (fs.fileFilter (file: file.hasExt "go") ../.)
      ../go.mod
      (fs.maybeMissing ../go.sum)
    ];
  };
in
buildGoModule {
  inherit pname src;
  version = "0.1.0";

  # Set to lib.fakeHash (then replace with the reported hash) once external Go deps are added.
  vendorHash = null;

  checkFlags = lib.optionals stdenv.hostPlatform.isLinux [ "-race" ];

  meta = {
    mainProgram = pname;
  };
}
