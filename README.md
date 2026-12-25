# ubuntu-laptop

Deja lista una laptop con Ubuntu 26.04 recién instalado, con Ansible.

## Usarlo

En la laptop, con el usuario que la va a usar, abrí la Terminal y pegá:

```bash
wget -qO /tmp/instalar.sh https://raw.githubusercontent.com/dalmirog/ubuntu-laptop/main/instalar.sh && bash /tmp/instalar.sh
```

Pide la contraseña, tarda según tu internet, y al final hay que reiniciar.

## Actualizar

```bash
actualizar
```

Instala la última release, muestra en qué versión quedó la compu y resume qué cambió. Si algo falla, la compu sigue figurando en la versión anterior.

## Qué hace

- **Instala** Chrome, Spotify, LibreOffice, VLC, qBittorrent, Remmina, Xournal++, Claude Desktop y Claude Code.
- **Saca** Thunderbird y Rhythmbox.
- **Configura** doble clic, touchpad, teclado inglés con ñ y acentos, hora argentina, tema claro u oscuro según la hora, iconos de la barra y Bluetooth.
- **Agrega accesos** a Google Drive, Google Docs e iCloud, que abren en su propia ventana.

## Cambiar algo

Casi todo está en [`config.yml`](config.yml). Cada cambio que llega a `main` y pasa la revisión se publica solo como release. El número y el resumen salen del título del commit:

| Título del commit | Versión | Qué ve quien usa la compu |
|---|---|---|
| `feat: agregar Telegram` | 1.2.0 → 1.3.0 | Nuevo: agregar Telegram |
| `fix: el teclado perdía la ñ` | 1.2.0 → 1.2.1 | Arreglado o mejorado: el teclado perdía la ñ |
| `feat!: cambiar de navegador` | 1.2.0 → 2.0.0 | Nuevo: cambiar de navegador |
| `docs:`, `chore:` y otros | 1.2.0 → 1.2.1 | No aparece |

Escribí los títulos pensando en quien los va a leer. Para juntar varios cambios antes de publicar, usá otra rama.

Los iconos de la barra y las preferencias vuelven a lo que diga `config.yml` en cada actualización.

## Notas

- Claude Code necesita un plan pago de Claude. Cada persona entra con su cuenta: acá no se guarda ninguna clave.
- Cowork, dentro de Claude Desktop, necesita la virtualización activada en la BIOS.
