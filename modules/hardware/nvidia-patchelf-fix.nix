{
  flake.modules.nixos.nvidia-patchelf-fix =
    { config, ... }:
    {
      # patchelf 0.19.2 в builder.sh nvidia-x11 ставит RW-LOAD с .dynamic
      # внахлёст с R-LOAD, и ld.so падает при записи в .dynamic ещё до
      # main(): nvidia-smi, nvidia-powerd и nvidia-cuda-mps-control ловят
      # SIGSEGV (NixOS/nixpkgs#576412, NixOS/patchelf#674). Библиотеки не
      # задеты, их patchelf трогает только через --set-rpath. Перепатчиваем
      # бинарники из нетронутых origBin с выравниванием 2 MiB, тогда
      # сегменты не пересекаются. patchelfUnstable (2025-08-13) баг не
      # обходит. Убрать, когда в nixpkgs приедет patchelf с #672.
      hardware.nvidia.package =
        config.boot.kernelPackages.nvidiaPackages.${config.hardware.nvidia.branch}.overrideAttrs
          (old: {
            postFixup = (old.postFixup or "") + ''
              for orig in "$bin"/origBin/*; do
                i="$bin/bin/$(basename "$orig")"
                install -m755 "$orig" "$i"
                patchelf --page-size 2097152 \
                  --interpreter "$(cat $NIX_CC/nix-support/dynamic-linker)" \
                  --set-rpath "$out/lib:$libPath" "$i"
              done
            '';
          });
    };
}
