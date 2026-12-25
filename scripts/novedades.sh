#!/usr/bin/env bash
# Resume en castellano los cambios entre dos versiones: novedades.sh v1.0.0 v1.2.0
# Solo muestra lo que nota quien usa la compu: feat, fix y perf.
set -euo pipefail
titulos=$(git log --no-merges --reverse --format=%s "$1..$2")
mostrar() { # mostrar "título" tipos
  local lineas
  lineas=$(sed -nE "s/^($2)(\([^)]*\))?!?: *(.*)/  - \3/p" <<< "$titulos")
  if [[ -n $lineas ]]; then printf '%s\n%s\n' "$1" "$lineas"; hubo=1; fi
}
hubo=0
mostrar "Nuevo:" feat
mostrar "Arreglado o mejorado:" "fix|perf"
if (( ! hubo )); then echo "Solo ajustes internos."; fi
