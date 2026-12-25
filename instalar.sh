#!/usr/bin/env bash
# Instala la última release de este repositorio y cuenta qué cambió.
# Después de la primera vez queda en la laptop como el comando "actualizar".
# El log es del usuario a propósito, por eso las redirecciones van sin sudo.
# shellcheck disable=SC2024
set -euo pipefail
REPO=https://github.com/dalmirog/ubuntu-laptop.git
CARPETA=/opt/ubuntu-laptop
MARCA=/etc/ubuntu-laptop-version
LOG=$HOME/actualizar.log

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

echo "Buscando la última versión..."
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

echo "Aplicando la versión $version. Puede tardar varios minutos."
(cd "$CARPETA" && sudo ansible-playbook --inventory localhost, \
  --extra-vars "usuario=$USER" local.yml 2>&1) |
  tee -a "$LOG" | sed -unE 's/^TASK \[(.*)\] \**$/  \1/p'
echo "$version" | sudo tee "$MARCA" > /dev/null

echo
if [[ -z $anterior ]]; then
  echo "Listo. Esta compu quedó en la versión $version."
elif [[ $anterior == "$version" ]]; then
  echo "Listo. Ya tenías la última versión: $version."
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
