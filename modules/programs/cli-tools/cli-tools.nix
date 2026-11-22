{ config, ... }:
let
  inherit (config.flake.lib) nixosMod hmMod;
  modules = [
    "eza"
    "yazi"
    "git"
    "hunk"
    "gh"
    "tmux"
    "tuios"
    "television"
    "nix-search-tv"
    # "zellij"
    "nixvim"
    "zoxide"
    "trash-cli"
    "btop"
    "oxker"
    "bat"
    "resterm"
    "mermaid"
    # "soundscope"
    # "cmus"
    # "rice"
    # "wallpaper-colorizer"
    "termshark"
    "bandwhich"
    "iftop"
    "bmon"
    "nmap"
    "netcat-gnu"
    "traceroute"
    "mtr"
    "dig"
    "whois"
    "curl"
    "httpie"
    "proton-pass-cli"
    "wget"
    "socat"
    "sshuttle"
    "openssl"
    "ripgrep"
    "fd"
    "fzf"
    "just"
    "gnumake"
    "stow"
    "p7zip"
    "atool"
    "unzip"
    "unrar"
    "playerctl"
    "tcpdump"
    "tldr"
    "python3"
    "jq"
    "dua"
    "pciutils"
    "ssh-to-age"
    "nix-inspect"
    "nh"
    "nvd"
    "nixfmt"
  ];
in
{
  flake.modules.nixos.cli-tools = {
    imports = map nixosMod modules;
  };

  flake.modules.homeManager.cli-tools = {
    imports = map hmMod modules;
  };
}
