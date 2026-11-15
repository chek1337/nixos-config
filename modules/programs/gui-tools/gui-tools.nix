{ config, ... }:
let
  inherit (config.flake.lib) nixosMod hmMod;
  modules = [
    "gui-browsers"
    "gui-code-editors"
    "telegram"
    "nautilus"
    "spicetify"
    "libreoffice"
    "zathura"
    "evince"
    "imv"
    "mpv"
    "obsidian"
    "wine"
    "vial"
    "impression"
    # "anydesk"
    "localsend"
    # "zoom"
    # "hibiki"
  ];
in
{
  flake.modules.nixos.gui-tools = {
    imports = map nixosMod modules;
  };

  flake.modules.homeManager.gui-tools = {
    imports = map hmMod modules;
  };
}
