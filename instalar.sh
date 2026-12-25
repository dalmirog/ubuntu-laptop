#!/usr/bin/env bash
# Instala la última release de este repositorio y cuenta qué cambió.
# Después de la primera vez queda en la laptop como el comando "actualizar".
# Con --detalle muestra todo lo que hace Ansible.
# El log es del usuario a propósito, por eso las redirecciones van sin sudo.
# shellcheck disable=SC2024
set -euo pipefail
REPO=https://github.com/dalmirog/ubuntu-laptop.git
CARPETA=/opt/ubuntu-laptop
MARCA=/etc/ubuntu-laptop-version
LOG=$HOME/actualizar.log
DETALLE=no
if [[ ${1:-} == --detalle ]]; then DETALLE=si; fi

if [[ $EUID -eq 0 ]]; then
  echo "Corré esto con tu usuario, sin sudo adelante."
  exit 1
fi
if [[ ! -S "/run/user/$EUID/bus" ]]; then
  echo "Corré esto desde la Terminal, dentro de la sesión gráfica."
  exit 1
fi

anterior=$(cat "$MARCA" 2>/dev/null || true)
fallo() {
  echo
  echo "No se pudo terminar la actualización."
  if [[ -n $anterior ]]; then echo "La compu sigue figurando en la versión $anterior."; fi
  grep -aE '^(fatal|failed|E:|\[ERROR\])' "$LOG" | tail -3 | cut -c1-300 || true
  echo "Probá de nuevo. Si vuelve a fallar, mandale este archivo a quien te configuró la compu:"
  echo "  $LOG"
  exit 1
}
trap fallo ERR

if [[ -z ${ACTUALIZAR_NUEVO:-} ]]; then echo "Buscando la última versión..."; fi
sudo true
: > "$LOG"
if ! command -v git >/dev/null || ! command -v ansible-playbook >/dev/null; then
  echo "Preparando la compu por primera vez..."
  sudo apt-get -o DPkg::Lock::Timeout=600 update >> "$LOG" 2>&1
  sudo DEBIAN_FRONTEND=noninteractive apt-get -o DPkg::Lock::Timeout=600 \
    install -y ansible git >> "$LOG" 2>&1
fi
if [[ ! -d $CARPETA/.git ]]; then
  sudo git clone --quiet "$REPO" "$CARPETA" >> "$LOG" 2>&1
fi
sudo git -C "$CARPETA" fetch --quiet --tags --force origin >> "$LOG" 2>&1
version=$(sudo git -C "$CARPETA" tag --list 'v[0-9]*' --sort=-v:refname | head -n 1)
if [[ -z $version ]]; then echo "El repositorio todavía no tiene releases." >> "$LOG"; false; fi
sudo git -C "$CARPETA" checkout --quiet --force "$version" >> "$LOG" 2>&1

# Si la release trae otra versión de este script, sigue con esa.
if [[ -z ${ACTUALIZAR_NUEVO:-} ]] && ! cmp -s "$0" "$CARPETA/instalar.sh"; then
  ACTUALIZAR_NUEVO=1 exec bash "$CARPETA/instalar.sh" "$@"
fi

# Barra de progreso: avanza con cada tarea de Ansible y gira mientras espera.
avance() {
  if [[ $DETALLE == si ]]; then cat; return; fi
  local total hechas=0 etapa="Empezando" linea="" parte="" fin=0 giro=0 lleno barra
  local ruedita=('|' '/' '-' "\\")
  total=$(cat "$CARPETA/local.yml" "$CARPETA"/tasks/*.yml | grep -cE '^ *- name:')
  while (( ! fin )); do
    if IFS= read -r -t 0.2 parte; then
      linea+=$parte
      if [[ $linea == "TASK ["* ]]; then hechas=$((hechas + 1)); fi
      if [[ $linea =~ ^TASK\ \[Etapa\ [0-9]/[0-9]:\ (.*)\] ]]; then
        etapa=${BASH_REMATCH[1]}
        if [[ ! -t 1 ]]; then echo "  $etapa..."; fi
      fi
      linea=""
    elif (( $? > 128 )); then
      linea+=$parte   # no llegó nada nuevo, o llegó media línea
    else
      fin=1
    fi
    if [[ -t 1 ]]; then
      giro=$(((giro + 1) % 4))
      lleno=$((hechas * 20 / total)); if (( lleno > 20 )); then lleno=20; fi
      printf -v barra '%*s' "$lleno" ''
      printf '\r\033[K  [%-20s] %s %s' "${barra// /#}" "$etapa" "${ruedita[giro]}"
    fi
  done
  if [[ -t 1 ]]; then printf '\r\033[K'; fi
}

if [[ -z $anterior ]]; then
  echo "Instalando la versión $version. Puede tardar varios minutos."
elif [[ $anterior == "$version" ]]; then
  echo "Ya tenés la última versión. Reviso que esté todo en orden."
else
  echo "Actualizando de $anterior a $version. Puede tardar varios minutos."
fi
(cd "$CARPETA" && sudo ansible-playbook --inventory localhost, \
  --extra-vars "usuario=$USER" local.yml 2>&1) | tee -a "$LOG" | avance
echo "$version" | sudo tee "$MARCA" > /dev/null

echo
if [[ -z $anterior ]]; then
  echo "Listo. Esta compu quedó en la versión $version."
elif [[ $anterior == "$version" ]]; then
  echo "Listo. Esta compu está en la versión $version."
else
  echo "Listo. Esta compu está en la versión $version (antes: $anterior)."
  echo
  (cd "$CARPETA" && sudo bash scripts/novedades.sh "$anterior" "$version") ||
    echo "No pude armar la lista de cambios."
fi
if [[ -f /var/run/reboot-required ]]; then
  echo
  echo "Hace falta reiniciarla cuando puedas."
fi
