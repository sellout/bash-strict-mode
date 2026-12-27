{pkgs, writers}: let
  body = ''
    exit 42 | true
    exit 0
  '';
  script = writers.writeStrictShellScript "script" body;
  bin = writers.writeStrictShellScriptBin "bin-script" body;
  app = writers.writeStrictShellApplication {
    name = "app";
    # Exercise strict mode independently of the writer's default options.
    bashOptions = [];
    text = body;
  };
in
  pkgs.runCommand "strict-shell-writers" {} ''
    for script in ${script} ${bin}/bin/bin-script ${app}/bin/app; do
      status=0
      "$script" || status=$?
      test "$status" -eq 42
    done
    touch "$out"
  ''
