{ ... }:
{
  flake.modules.homeManager.proton-pass-cli =
    { pkgs, ... }:
    {
      home.packages = [ pkgs.proton-pass-cli ];
    };
}
