{
  lib,
  buildGoModule,
}:
let
  pname = "app"; # Match your go.mod binary name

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

  checkFlags = [ "-race" ];

  meta.mainProgram = pname;
}
