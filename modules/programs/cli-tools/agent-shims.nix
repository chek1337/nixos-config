{ ... }:
let
  # Запуск через локальный HTTP-прокси v2rayN.
  proxy = "http://127.0.0.1:10808";
  proxyEnv = ''
    unset all_proxy ALL_PROXY
    export http_proxy=${proxy} https_proxy=${proxy} HTTP_PROXY=${proxy} HTTPS_PROXY=${proxy}
  '';
in
{
  # AI-агенты ставятся НЕ из nixpkgs, а официальными установщиками в $HOME (как
  # на обычных дистрибутивах и как ожидает Orca): так работают их собственные
  # самообновления (`claude update`, `codex update`, `opencode upgrade`, ...),
  # и не нужно ждать, пока свежая версия доедет до nixos-unstable.
  #
  # Nix кладёт только шимы. При первом запуске шим ставит агента официальным
  # установщиком (через прокси), дальше просто exec'ает его. Бинарники
  # glibc-сборок работают через programs.nix-ld (включён в nixos-классе).
  # Обновить всех разом: `agents-update`.
  flake.modules.homeManager.agent-shims =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      shimDir = "${config.home.homeDirectory}/.local/share/agent-shims";
      npmPrefix = "$HOME/.npm-global";

      # Что нужно установщикам; в PATH самих агентов это не попадает.
      installPath = lib.makeBinPath (
        with pkgs;
        [
          bash
          coreutils
          curl
          findutils
          gawk
          gnugrep
          gnused
          gnutar
          gzip
          unzip
          xz
          nodejs
        ]
      );

      # npm-агенты живут в своём prefix; NPM_CONFIG_PREFIX отдаём и самому
      # агенту, чтобы его встроенный автоапдейт (`npm i -g`) писал туда же,
      # а не в read-only /nix/store.
      npmAgent = pkg: bin: {
        bin = "${npmPrefix}/bin/${bin}";
        env = ''
          export NPM_CONFIG_PREFIX="${npmPrefix}"
          export PATH="$PATH:${pkgs.nodejs}/bin"
        '';
        install = "npm install -g --ignore-scripts ${pkg}";
        update = "npm install -g --ignore-scripts ${pkg}@latest";
      };

      # bin — куда кладёт бинарник официальный установщик;
      # proxy — запускать ли самого агента через прокси (ставятся все через него).
      agents = {
        claude = {
          bin = "$HOME/.local/bin/claude";
          proxy = true;
          install = "curl -fsSL https://claude.ai/install.sh | bash";
          update = ''"$bin" update'';
        };
        codex = {
          bin = "$HOME/.local/bin/codex";
          proxy = true;
          install = "curl -fsSL https://chatgpt.com/codex/install.sh | CODEX_NON_INTERACTIVE=1 sh";
          update = ''"$bin" update'';
        };
        opencode = {
          bin = "$HOME/.opencode/bin/opencode";
          install = "curl -fsSL https://opencode.ai/install | bash -s -- --no-modify-path";
          update = ''"$bin" upgrade'';
        };
        kimi = {
          bin = "$HOME/.kimi-code/bin/kimi";
          install = "curl -fsSL https://code.kimi.com/kimi-code/install.sh | KIMI_NO_MODIFY_PATH=1 bash";
          # Самообновления нет — повторный запуск установщика ставит latest.
          update = "curl -fsSL https://code.kimi.com/kimi-code/install.sh | KIMI_NO_MODIFY_PATH=1 bash";
        };
        gemini = npmAgent "@google/gemini-cli" "gemini";
        pi = npmAgent "@earendil-works/pi-coding-agent" "pi";
        openspec = npmAgent "@fission-ai/openspec" "openspec";
      };

      # Окружение установщика: прокси + утилиты; ~/.local/bin в PATH, чтобы
      # установщики не дописывали его в read-only ~/.zshrc.
      installEnv = ''
        ${proxyEnv}
        export PATH="$HOME/.local/bin:${installPath}:$PATH"
      '';

      mkShim = name: a: useProxy: {
        executable = true;
        text = ''
          #!/bin/sh
          bin="${a.bin}"
          ${a.env or ""}
          if [ ! -x "$bin" ]; then
            # Orca и др. дёргают `<agent> --version` пачками: без лока каждый
            # вызов запускал бы свой установщик. Занято — сразу выходим.
            exec 9>"''${XDG_RUNTIME_DIR:-/tmp}/agent-shims-${name}.lock"
            if ! ${pkgs.util-linux}/bin/flock -n 9; then
              echo "agent-shims: ${name} уже устанавливается, попробуй позже" >&2
              exit 1
            fi
            if [ ! -x "$bin" ]; then
              echo "agent-shims: ${name} не установлен, ставлю официальным установщиком..." >&2
              (
                ${installEnv}
                ${a.install}
              )
            fi
            [ -x "$bin" ] || { echo "agent-shims: не удалось установить ${name}" >&2; exit 1; }
            exec 9>&-
          fi
          ${lib.optionalString useProxy proxyEnv}
          exec "$bin" "$@"
        '';
      };

      agents-update = pkgs.writeShellScriptBin "agents-update" (
        lib.concatStrings (
          lib.mapAttrsToList (name: a: ''
            bin="${a.bin}"
            if [ -x "$bin" ]; then
              echo "==> ${name}"
              (
                ${a.env or ""}
                ${installEnv}
                ${a.update}
              ) || echo "agents-update: ${name} не обновился" >&2
            else
              echo "==> ${name}: не установлен (поставится при первом запуске)"
            fi
          '') agents
        )
      );
    in
    {
      # Шимы идут первыми в PATH, раньше ~/.local/bin, где лежат настоящие
      # claude/codex: так они всегда идут через прокси, а *-no-proxy — напрямую.
      # Orca резолвит бинарники именно `claude`/`codex` через PATH при любом
      # запуске, включая возобновление сессий (--resume / resume / fork).
      home.sessionPath = lib.mkBefore [ shimDir ];

      home.packages = [ agents-update ];

      home.file = lib.mkMerge (
        lib.mapAttrsToList (
          name: a:
          {
            ".local/share/agent-shims/${name}" = mkShim name a (a.proxy or false);
          }
          // lib.optionalAttrs (a.proxy or false) {
            ".local/share/agent-shims/${name}-no-proxy" = mkShim name a false;
          }
        ) agents
      );
    };
}
