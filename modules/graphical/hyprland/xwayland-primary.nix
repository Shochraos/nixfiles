{
  den.aspects.hyprland.provides.to-users.homeManager =
    {
      lib,
      pkgs,
      osConfig,
      ...
    }:
    let
      primaryOutputs = builtins.attrNames (
        lib.filterAttrs (_: output: output.primary) osConfig.host.outputs
      );

      xwaylandPrimary = pkgs.writeShellApplication {
        name = "xwayland-primary";
        runtimeInputs = [
          pkgs.coreutils
          pkgs.gnugrep
          pkgs.xrandr
        ];
        text = ''
          output="$1"
          for _ in $(seq 20); do
            xrandr --output "$output" --primary 2>/dev/null || true
            state="$(xrandr --query 2>/dev/null)" || state=""
            if grep -q "^$output connected primary " <<<"$state"; then
              exit 0
            fi
            sleep 0.5
          done
          echo "xwayland-primary: output $output did not become primary" >&2
          exit 1
        '';
      };

      setPrimary = output: ''hl.exec_cmd("${lib.getExe xwaylandPrimary} ${output}")'';
    in
    {
      wayland.windowManager.hyprland.extraConfig = lib.concatMapStrings (output: ''
        hl.on("hyprland.start", function()
          ${setPrimary output}
        end)
        hl.on("monitor.layout_changed", function()
          ${setPrimary output}
        end)
      '') primaryOutputs;
    };
}
