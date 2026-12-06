{
  lib,
  writeShellApplication,
  coreutils,
  procps,
  socat,
  vm,
}:

writeShellApplication {
  name = "plasma-preview-shot";
  runtimeInputs = [
    coreutils
    procps
    socat
  ];
  text = ''
    vm=${lib.getExe vm}
  ''
  + builtins.readFile ./shot.sh;
}
