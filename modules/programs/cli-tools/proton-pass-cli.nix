{ ... }:
{
  flake.modules.homeManager.proton-pass-cli =
    { config, pkgs, ... }:
    {
      home.packages = [
        (
          if config.settings.isDesktop then
            pkgs.symlinkJoin {
              name = "proton-pass-cli-${pkgs.proton-pass-cli.version}";
              paths = [ pkgs.proton-pass-cli ];
              nativeBuildInputs = [ pkgs.makeWrapper ];
              postBuild = ''
                # Use the desktop Secret Service; the kernel keyring can deny access
                # in NixOS sessions and does not persist across reboots.
                wrapProgram "$out/bin/pass-cli" \
                  --set-default PROTON_PASS_LINUX_KEYRING dbus
              '';
            }
          else
            pkgs.proton-pass-cli
        )
      ];
    };
}
