{ inputs, ... }:
let
  # Запуск через локальный HTTP-прокси v2rayN.
  proxyEnv = ''
    exec env -u all_proxy -u ALL_PROXY \
      http_proxy=http://127.0.0.1:10808 \
      https_proxy=http://127.0.0.1:10808 \
      HTTP_PROXY=http://127.0.0.1:10808 \
      HTTPS_PROXY=http://127.0.0.1:10808 \
  '';
in
{
  flake.modules.homeManager.agent-shims =
    {
      config,
      pkgs,
      ...
    }:
    let
      claude = inputs.claude-code-nix.packages.${pkgs.stdenv.hostPlatform.system}.claude-code;
      codex = pkgs.codex;
      shimDir = "${config.home.homeDirectory}/.local/share/agent-shims";
    in
    {
      # Шимы идут первыми в PATH: claude/codex всегда идут через прокси,
      # *-no-proxy — напрямую к store-путям, минуя шимы и обёртки.
      # Orca резолвит бинарники именно `claude`/`codex` через PATH при любом
      # запуске, включая возобновление сессий (--resume / resume / fork).
      home.sessionPath = [ shimDir ];

      home.file = {
        ".local/share/agent-shims/claude" = {
          executable = true;
          text = ''
            #!/bin/sh
            ${proxyEnv}${claude}/bin/claude "$@"
          '';
        };
        ".local/share/agent-shims/codex" = {
          executable = true;
          text = ''
            #!/bin/sh
            ${proxyEnv}${codex}/bin/codex "$@"
          '';
        };
        ".local/share/agent-shims/claude-no-proxy" = {
          executable = true;
          text = ''
            #!/bin/sh
            exec ${claude}/bin/claude "$@"
          '';
        };
        ".local/share/agent-shims/codex-no-proxy" = {
          executable = true;
          text = ''
            #!/bin/sh
            exec ${codex}/bin/codex "$@"
          '';
        };
      };
    };
}
