{
  lib,
  pkgs,
  shellcheck-nix-attributes,
}: let
  stage0 = import ./stage0.nix {inherit pkgs shellcheck-nix-attributes;};

  strictBuilder = import ./strict-builder.nix;

  bash-strict-mode = pkgs.callPackage ../packages/bash-strict-mode.nix {
    inherit strictBuilder;
    inherit (stage0) shellchecked;
  };

  ## This takes a derivation and ensures its shell snippets are run in
  ## strict mode.
  strictDerivation = strictBuilder (lib.getExe bash-strict-mode);

  ## Keep the native Bash shebang. A script such as strict-bash cannot
  ## itself be a shebang interpreter on every supported platform.
  withStrictMode = text: ''
    # shellcheck source=/dev/null
    source ${bash-strict-mode}/bin/strict-mode.bash
    ${text}
  '';
in
  stage0
  // {
    inherit strictDerivation;

    writeStrictShellScript = name: text:
      pkgs.writeShellScript name (withStrictMode text);

    writeStrictShellScriptBin = name: text:
      pkgs.writeShellScriptBin name (withStrictMode text);

    writeStrictShellApplication = args:
      pkgs.writeShellApplication (args // {text = withStrictMode args.text;});

    ## Similar to `self.lib.drv`, but also runs shellcheck (provided
    ## as a convenience, since this flake depends on
    ## shellcheck-nix-attributes already).
    checkedDrv = drv: stage0.shellchecked (strictDerivation drv);
  }
