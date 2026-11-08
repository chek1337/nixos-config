{ config, inputs, ... }:
let
  flakeConfig = config;
  hostname = "laptop-asus";
  username = "chek";
  modules = [
    "desktop"
    "homestation"
    "networking"
    "asus-laptop-hardware"
    "nvidia-patchelf-fix"
    "touchpad"
    "remote-access"
    "eltex-proxy-aliases"
    "orca"
  ];
  sharedSettings = {
    isLaptop = true;
    hasBluetooth = true;
    wireguardConfigName = "wireguard-isakin";
    wireguardExtraConfigs = [ "wireguard-isakin" ];
    amneziaWgExtraConfigs = [
      "amnezia-chumakov"
      "amnezia-chumakov-2"
    ];
    kanataKeyboardDevices = [ "/dev/input/by-path/platform-i8042-serio-0-event-kbd" ];
    colorScheme = "nord";

    enableMoonlightClient = true;

    work = {
      name = "Лойченко Данила";
      email = "danila.loichenko@eltex.loc";
      sshKeyPath = "/home/chek/.ssh/09_06_26_work";
    };
  };
in
{
  flake = {
    nixosConfigurations.${hostname} = flakeConfig.flake.lib.mkSystems.linux username hostname;
    nixosConfigurations."iso-${hostname}" = flakeConfig.flake.lib.mkSystems.iso username hostname;
    homeConfigurations."${username}@${hostname}" =
      flakeConfig.flake.lib.mkHomes.home-linux username hostname;

    modules.nixos."hosts/${hostname}" = {
      imports = (flakeConfig.flake.lib.loadNixosModules modules) ++ [
        inputs.nixos-hardware.nixosModules.asus-fa507nv
        ./_hardware-configuration.nix
      ];

      settings = sharedSettings;

      # swapDevices = [
      #   {
      #     device = "/var/lib/swapfile";
      #     size = 16 * 1024; # 16 GiB
      #   }
      # ];
    };
    modules.homeManager."hosts/${hostname}" = {
      imports = flakeConfig.flake.lib.loadHmModules modules;

      settings = sharedSettings;

      services.niri.blur.enable = false;

      services.niri.outputs.eDP-2 = {
        mode = "1920x1080@144.063";
        variableRefreshRate = "on-demand";
      };
      services.pttkey.bindings = {
        mouse = {
          keys = [ "BTN_EXTRA" ];
          devicePath = "/dev/input/event1";
        };
        kbd = {
          keys = [ "KEY_F13" ];
        };
      };
    };
  };
}
