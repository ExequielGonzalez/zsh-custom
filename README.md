# Zsh Custom Setup

Configuración personalizada de Zsh con plugins, prompt moderno y aliases útiles.

## Descripción

Este proyecto proporciona un script de instalación (`setup.sh`) que configura automáticamente un entorno de Zsh personalizado con:

- **Antidote**: Gestor de plugins ligero para Zsh
- **Starship**: Prompt moderno y personalizable
- **Plugins esenciales**: Autosuggestions, completions, y opcionalmente syntax highlighting
- **Aliases útiles**: Para Git, Docker, Kubernetes, y comandos comunes
- **Configuración optimizada**: Para rendimiento en WSL y sistemas Linux

## Características

### Plugins incluidos
- `zsh-users/zsh-autosuggestions` - Sugerencias automáticas de comandos
- `zsh-users/zsh-completions` - Completado avanzado de comandos
- `zsh-users/zsh-syntax-highlighting` - Resaltado de sintaxis (opcional, usar `--full`)

### Aliases incluidos
- **Git**: `g`, `gs`, `gd`, `gc`, `gco`, `gb`, `gl`, etc.
- **Docker**: `dps`, `dpa`, `dstats`, `dimg`, etc.
- **Kubernetes**: `k`, `kgp`, `kgs`, `kd`, etc.
- **Sistema**: `ll`, `la`, `..`, `...`, `cls`, etc.

### Funciones útiles
- `mkcd` - Crear directorio y entrar
- `extract` - Extraer archivos comprimidos
- `fh` - Búsqueda interactiva en historial (requiere fzf)
- `topmem` / `topcpu` - Procesos que más recursos usan
- `backup` - Backup rápido de archivos

### Integraciones
- **Starship**: Prompt moderno con información de Git, directorio, etc.
- **fzf**: Búsqueda fuzzy (si está instalado)
- **z.sh**: Navegación rápida por directorios (si existe)

## Requisitos

- Linux (Ubuntu, CentOS, Fedora, Arch, etc.)
- `git` y `curl` instalados
- Opcional: `fzf`, `z.sh` para funcionalidades extra

## Instalación

1. Clona este repositorio:
   ```bash
   git clone https://github.com/tu-usuario/zsh-custom.git
   cd zsh-custom
   ```

2. Ejecuta el script de instalación:
   ```bash
   ./setup.sh
   ```

### Opciones del script

- `--force` / `-f`: Forzar reinstalación de componentes
- `--update`: Actualizar componentes existentes
- `--full`: Instalar configuración completa (incluye syntax highlighting)
- `--help` / `-h`: Mostrar ayuda

Ejemplos:
```bash
# Instalación completa con syntax highlighting
./setup.sh --full

# Actualizar configuración existente
./setup.sh --update

# Forzar reinstalación
./setup.sh --force
```

## Uso

Después de la instalación:

1. **Cambiar shell por defecto** (opcional):
   ```bash
   chsh -s $(which zsh)
   ```

2. **Reiniciar terminal** o ejecutar:
   ```bash
   exec zsh
   ```

### Configuración personal

Puedes agregar configuraciones personalizadas en `~/.zshrc.local` (se carga al final).

### Starship

Para ver los iconos correctamente, instala una Nerd Font:
- Descarga desde: https://github.com/ryanoasis/nerd-fonts/releases
- Recomendada: CaskaydiaCove Nerd Font

## Estructura de archivos

Después de la instalación se crean/modifican:

- `~/.zshrc` - Configuración principal de Zsh
- `~/.zsh_plugins.txt` - Lista de plugins
- `~/.zsh_plugins.sh` - Plugins generados por antidote
- `~/.config/starship.toml` - Configuración de Starship
- `~/.antidote/` - Directorio de antidote
- `~/.local/bin/` - Binarios locales (starship)

## Desinstalación

Para desinstalar:

1. Restaurar shell anterior:
   ```bash
   chsh -s /bin/bash  # o tu shell anterior
   ```

2. Remover archivos:
   ```bash
   rm -rf ~/.antidote ~/.zsh_plugins.* ~/.config/starship.toml
   rm -rf ~/.local/bin/starship
   ```

3. Restaurar `~/.zshrc` desde backup (si existe).

## Compatibilidad

- ✅ **WSL2**: Configuración optimizada (ligera por defecto)
- ✅ **Ubuntu/Debian**: Instalación automática de dependencias
- ✅ **CentOS/RHEL/Fedora**: Instalación automática
- ✅ **Arch Linux**: Instalación automática
- ✅ **macOS**: Manual (no probado automáticamente)

## Contribuir

1. Fork el proyecto
2. Crea una rama para tu feature (`git checkout -b feature/nueva-funcionalidad`)
3. Commit tus cambios (`git commit -am 'Agrega nueva funcionalidad'`)
4. Push a la rama (`git push origin feature/nueva-funcionalidad`)
5. Abre un Pull Request

## Licencia

Este proyecto está bajo la Licencia MIT. Ver `LICENSE` para más detalles.

## Autor

Exequiel Gonzalez - contact@exequielgonzalez.com.ar

## Agradecimientos

- [Antidote](https://github.com/mattmc3/antidote) - Gestor de plugins
- [Starship](https://starship.rs/) - Prompt moderno
- [Oh My Zsh](https://ohmyz.sh/) - Inspiración para aliases</content>
<parameter name="filePath">/home/egonzalez/software/zsh-custom/README.md