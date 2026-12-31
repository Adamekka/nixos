# Development on this PC, mostly what the Git hooks of the Swift server repositories need.
{
  config,
  lib,
  pkgs,
  ...
}:

let
  # What the servers link against. Swift only looks for libraries in standard folders by itself.
  libraries = with pkgs; [
    libjpeg
    zlib
  ];
  swift = pkgs.writeShellScript "swift" ''
    export CPATH=${lib.makeIncludePath libraries}''${CPATH:+:$CPATH}
    export PATH=${
      lib.makeBinPath [
        pkgs.binutils
        pkgs.pkg-config
        pkgs.swift
        pkgs.swiftpm
      ]
    }:$PATH
    export PKG_CONFIG_PATH=${
      lib.makeSearchPathOutput "dev" "lib/pkgconfig" libraries
    }''${PKG_CONFIG_PATH:+:$PKG_CONFIG_PATH}
    # The linker needs options, because Swift doesn't pass LIBRARY_PATH on to it.
    if [[ ''${1-} == @(build|run|test) ]]; then
      set -- "$1" ${
        lib.concatMapStringsSep " " (
          library: "-Xlinker -L${lib.getLib library}/lib -Xlinker -rpath=${lib.getLib library}/lib"
        ) libraries
      } "''${@:2}"
    fi
    exec swift "$@"
  '';
in
{
  environment.systemPackages = [
    pkgs.bun
    pkgs.nodejs
    pkgs.swiftformat
    pkgs.swiftlint
  ]
  ++
    lib.mapAttrsToList
      (
        name: command:
        pkgs.writeShellScriptBin name ''
          # Swift's tests leave the process group that lefthook kills when a push is cancelled, so
          # they would run on. systemd ends them, because their unit is bound to the one of lefthook,
          # and that one to the unit of the agent. Logins without a desktop have no user unit.
          binding=()
          if [[ $(</proc/self/cgroup) =~ /user@.*/([^/]+\.(scope|service))(/|$) ]]; then
            # systemd-run drops single backslashes, which GitHub Desktop has in the name of its unit.
            binding=(--property="BindsTo=''${BASH_REMATCH[1]//\\/\\\\}")
          fi
          # Without a description, systemd writes the whole command to the journal, with the address
          # that a push goes to.
          exec ${config.systemd.package}/bin/systemd-run --user --scope --quiet --collect \
            --description=${name} --expand-environment=no --slice=swift.slice "''${binding[@]}" \
            ${command} "$@"
        ''
      )
      {
        inherit swift;
        lefthook = lib.getExe pkgs.lefthook;
      };

  # ~/.gitconfig overrides this. It needs the same address, because the sandbox of VS Code hides
  # this file.
  programs.git.config.user.email = "68786400+Adamekka@users.noreply.github.com";

  # Hooks and Swift only get the CPU time that games and the desktop leave over. `nice` can't do
  # that, because it doesn't count between the slices of an agent and of the desktop.
  systemd.user.slices.swift.sliceConfig.CPUWeight = "idle";

  # The default is the journal. Test databases wrote tens of gigabytes to it within hours, and the
  # alert for a stopped Docker could quote a container instead of Docker.
  virtualisation.docker.logDriver = "local";
}
