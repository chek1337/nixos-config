{
  flake.modules.nixos.power =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      isLaptop = config.settings.isLaptop;
      sleepControl = pkgs.writeShellApplication {
        name = "sleep-control";
        runtimeInputs = [
          pkgs.systemd
          pkgs.libnotify
        ];
        text = ''
          unit=keep-awake.service

          state() {
            systemctl --user show "$unit" --property=ActiveState --value
          }

          report() {
            case "$(state)" in
              active|activating) echo "Сон заблокирован" ;;
              inactive) echo "Сон разрешён" ;;
              *) echo "Ошибка службы блокировки сна: systemctl --user status $unit" >&2; return 1 ;;
            esac
          }

          case "''${1:-status}" in
            off) systemctl --user start "$unit" ;;
            on) systemctl --user stop "$unit" ;;
            toggle)
              current=$(state)
              case "$current" in
                active|activating) systemctl --user stop "$unit" ;;
                *) systemctl --user start "$unit" ;;
              esac
              ;;
            status) ;;
            *) echo "Использование: sleep-control {on|off|toggle|status}" >&2; exit 2 ;;
          esac

          message=$(report)
          echo "$message"
          if [[ "''${1:-status}" == toggle ]]; then
            notify-send --app-name="Управление сном" "$message" || true
          fi
        '';
      };
    in
    {
      services.upower = {
        enable = true;
      }
      // lib.optionalAttrs isLaptop {
        percentageLow = 20;
        percentageCritical = 10;
        percentageAction = 5;
        criticalPowerAction = "PowerOff";
      };

      powerManagement.enable = lib.mkIf isLaptop true;

      # Desktop: disable laptop-oriented services that may be pulled in
      services.power-profiles-daemon.enable = lib.mkIf (!isLaptop) (lib.mkForce false);

      environment.systemPackages = [ sleepControl ] ++ lib.optional isLaptop pkgs.swayidle;
      environment.shellAliases = {
        sleep-off = "sleep-control off";
        sleep-on = "sleep-control on";
        sleep-toggle = "sleep-control toggle";
        sleep-status = "sleep-control status";
      };

      # Started manually; no wantedBy means the block resets after logout/reboot.
      systemd.user.services.keep-awake = {
        description = "Manually block sleep and idle actions";
        partOf = [ "graphical-session.target" ];
        serviceConfig = {
          Type = "exec";
          ExecStart = lib.concatStringsSep " " [
            "${pkgs.systemd}/bin/systemd-inhibit"
            "--what=idle:sleep --mode=block --who=keep-awake"
            "--why='Manual sleep block'"
            "${pkgs.coreutils}/bin/sleep infinity"
          ];
          Restart = "on-failure";
        };
      };

      # Laptop: idle management with swayidle
      systemd.user.services.swayidle = lib.mkIf isLaptop {
        description = "Idle manager for Wayland";
        partOf = [ "graphical-session.target" ];
        wantedBy = [ "graphical-session.target" ];
        serviceConfig = {
          ExecStart = lib.concatStringsSep " " [
            "${pkgs.swayidle}/bin/swayidle -w"
            "timeout 300 'noctalia msg session lock'"
            "timeout 600 'niri msg action power-off-monitors'"
            "resume 'niri msg action power-on-monitors'"
            # Respect the manual block and inhibitors held by applications.
            "timeout 900 'systemctl --check-inhibitors=yes suspend'"
            # Lock on any suspend (lid close, manual, low battery, idle-suspend).
            # `-w` makes swayidle hold logind's sleep inhibitor and wait for the
            # lock to come up before the machine actually sleeps.
            "before-sleep 'noctalia msg session lock'"
          ];
          Restart = "on-failure";
        };
      };
    };
}
