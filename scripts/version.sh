#!/usr/bin/env bash
# Imprime el número de la próxima release, según los commits desde la última.
#   algo incompatible (feat!: o BREAKING CHANGE) sube el primero, feat: el segundo
#   y todo lo demás el tercero. No imprime nada si no hay commits nuevos.
set -euo pipefail
ultima=$(git describe --tags --abbrev=0 --match 'v[0-9]*' 2>/dev/null || true)
if [[ -z $ultima ]]; then echo v1.0.0; exit; fi
[[ $(git rev-list --count "$ultima..HEAD") -gt 0 ]] || exit 0

IFS=. read -r mayor menor parche <<< "${ultima#v}"
titulos=$(git log --no-merges --format=%s "$ultima..HEAD")
textos=$(git log --no-merges --format=%B "$ultima..HEAD")
if grep -qE '^[a-z]+(\([^)]*\))?!:' <<< "$titulos" || grep -qE '^BREAKING[ -]CHANGE:' <<< "$textos"; then
  echo "v$((mayor + 1)).0.0"
elif grep -qE '^feat(\([^)]*\))?:' <<< "$titulos"; then
  echo "v$mayor.$((menor + 1)).0"
else
  echo "v$mayor.$menor.$((parche + 1))"
fi
