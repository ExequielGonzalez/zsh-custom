#!/bin/bash
set -e

# Flags
FORCE=0
FULL=0
UPDATE=0

while [ "$#" -gt 0 ]; do
  case "$1" in
    -f|--force) FORCE=1; shift ;;
    --full) FULL=1; shift ;;
    --update) UPDATE=1; shift ;;
    -h|--help) echo "Uso: $0 [--force|-f] [--update] [--full]"; exit 0 ;;
    *) shift ;;
  esac
done

check_deps() {
  for cmd in git curl; do
    command -v "$cmd" &>/dev/null || { echo "Se necesita $cmd. Instalalo e intentá de nuevo."; exit 1; }
  done
}

is_wsl() {
  grep -qi 'microsoft' /proc/version 2>/dev/null || grep -qi 'wsl' /proc/version 2>/dev/null
}

# Detectar si se está corriendo con sudo/root y apuntar al home del usuario real
TARGET_USER=$(id -un)
TARGET_HOME="$HOME"
if [ "$(id -u)" -eq 0 ] && [ -n "$SUDO_USER" ]; then
  TARGET_USER="$SUDO_USER"
  TARGET_HOME=$(getent passwd "$SUDO_USER" | cut -d: -f6)
  if [ -z "$TARGET_HOME" ]; then
    TARGET_HOME="/home/$TARGET_USER"
  fi
  log "Ejecutando como root: instalando para $TARGET_USER en $TARGET_HOME"
fi

# Rutas derivadas según el usuario objetivo
ANTIDOTE_DIR="$TARGET_HOME/.antidote"
LOCAL_BIN_DIR="$TARGET_HOME/.local/bin"
ZSH_PLUGINS="$TARGET_HOME/.zsh_plugins.txt"
ZSH_PLUGINS_SH="$TARGET_HOME/.zsh_plugins.sh"
ZSHRC_PATH="$TARGET_HOME/.zshrc"
STARSHIP_CONFIG_DIR="$TARGET_HOME/.config"

echo "🚀 Instalando configuración de zsh personalizada..."
if is_wsl; then
  log "WSL detectado: aplicando configuración ligera (sin syntax-highlighting por defecto)"
fi

# Colores
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

log() { echo -e "${GREEN}[✓]${NC} $1"; }
warn() { echo -e "${YELLOW}[!]${NC} $1"; }
error() { echo -e "${RED}[✗]${NC} $1"; }

# 1. Verificar e instalar zsh si no existe
if ! command -v zsh &> /dev/null; then
    log "Instalando zsh..."
    if command -v apt &> /dev/null; then
        sudo apt update && sudo apt install -y zsh
    elif command -v yum &> /dev/null; then
        sudo yum install -y zsh
    elif command -v dnf &> /dev/null; then
        sudo dnf install -y zsh
    elif command -v pacman &> /dev/null; then
        sudo pacman -S --noconfirm zsh
    else
        error "No se pudo instalar zsh automáticamente. Instálalo manualmente."
        exit 1
    fi
else
    log "zsh ya instalado: $(zsh --version)"
fi

# 2. Instalar antidote si no existe (o actualizar si --force/--update)
if [ ! -d "$ANTIDOTE_DIR" ] || [ "$FORCE" -eq 1 ] || [ "$UPDATE" -eq 1 ]; then
    log "Instalando/actualizando antidote en $ANTIDOTE_DIR..."
    if ! command -v git &> /dev/null; then
        error "git no está instalado. Instalalo e intentá de nuevo."
        exit 1
    fi
    rm -rf "$ANTIDOTE_DIR"
    if [ "$(id -u)" -eq 0 ] && [ "$TARGET_USER" != "root" ]; then
      sudo -u "$TARGET_USER" git clone https://github.com/mattmc3/antidote.git "$ANTIDOTE_DIR"
      sudo -u "$TARGET_USER" chmod +x "$ANTIDOTE_DIR/functions/antidote" "$ANTIDOTE_DIR/functions/antidote-"* || true
    else
      git clone https://github.com/mattmc3/antidote.git "$ANTIDOTE_DIR"
      chmod +x "$ANTIDOTE_DIR/functions/antidote" "$ANTIDOTE_DIR/functions/antidote-"* || true
    fi
    chown -R "$TARGET_USER":"$TARGET_USER" "$ANTIDOTE_DIR" || true
else
    log "antidote ya instalado"
fi

# 3. Instalar Starship si no existe (o actualizar si --force/--update)
if ! command -v starship &> /dev/null || [ "$FORCE" -eq 1 ] || [ "$UPDATE" -eq 1 ]; then
    log "Instalando/actualizando starship..."
    if ! command -v curl &> /dev/null; then
        error "curl no está instalado. Instalalo e intentá de nuevo."
        exit 1
    fi
    # Asegurarse de que el directorio de bin exista (evita error del instalador)
    mkdir -p "$LOCAL_BIN_DIR"
    chmod 755 "$LOCAL_BIN_DIR"
    chown "$TARGET_USER":"$TARGET_USER" "$LOCAL_BIN_DIR" >/dev/null 2>&1 || true
    # Ejecutar el instalador sin prompt interactivo (-y). Ejecutar como el usuario objetivo si corresponde.
    if [ "$(id -u)" -eq 0 ] && [ "$TARGET_USER" != "root" ]; then
      if ! sudo -u "$TARGET_USER" bash -c 'curl -sS https://starship.rs/install.sh | sh -s -- -b "'"$LOCAL_BIN_DIR"'" -y'; then
        warn "La instalación de starship falló. Intentá ejecutar manualmente: sudo -u $TARGET_USER curl -sS https://starship.rs/install.sh | sh -s -- -b \"$LOCAL_BIN_DIR\" -y"
      fi
    else
      if ! curl -sS https://starship.rs/install.sh | sh -s -- -b "$LOCAL_BIN_DIR" -y; then
        warn "La instalación de starship falló. Intentá ejecutar manualmente: curl -sS https://starship.rs/install.sh | sh -s -- -b \"$LOCAL_BIN_DIR\" -y"
      fi
    fi
    if ! command -v starship &> /dev/null; then
        warn "starship no quedó en PATH; agregando $LOCAL_BIN_DIR a PATH para esta sesión"
        export PATH="$LOCAL_BIN_DIR:$PATH"
    fi
else
    log "starship ya instalado"
fi

# 4. Crear ~/.zsh_plugins.txt
log "Configurando plugins..."
cat > "$ZSH_PLUGINS" << 'EOF'
# Plugins ligeros (sin syntax-highlighting por rendimiento en WSL)
zsh-users/zsh-autosuggestions
zsh-users/zsh-completions
EOF
# Agregar syntax-highlighting si se pidió instalación completa
if [ "$FULL" -eq 1 ]; then
  if ! grep -q '^zsh-users/zsh-syntax-highlighting' "$ZSH_PLUGINS"; then
    echo 'zsh-users/zsh-syntax-highlighting' >> "$ZSH_PLUGINS"
    log "Se agregó zsh-syntax-highlighting al listado de plugins"
  fi
fi

# 5. Generar plugins con antidote (solo si no existe o con --force/--update)
export PATH="$ANTIDOTE_DIR:$LOCAL_BIN_DIR:$PATH"
if [ ! -f "$ZSH_PLUGINS_SH" ] || [ "$FORCE" -eq 1 ] || [ "$UPDATE" -eq 1 ]; then
  if command -v antidote &>/dev/null || [ -d "$ANTIDOTE_DIR" ]; then
    if [ -x "$ANTIDOTE_DIR/functions/antidote" ]; then
      if [ "$(id -u)" -eq 0 ] && [ "$TARGET_USER" != "root" ]; then
        sudo -u "$TARGET_USER" "$ANTIDOTE_DIR/functions/antidote" bundle < "$ZSH_PLUGINS" > "$ZSH_PLUGINS_SH"
      else
        "$ANTIDOTE_DIR/functions/antidote" bundle < "$ZSH_PLUGINS" > "$ZSH_PLUGINS_SH"
      fi
    else
      antidote bundle < "$ZSH_PLUGINS" > "$ZSH_PLUGINS_SH"
    fi
    chown "$TARGET_USER":"$TARGET_USER" "$ZSH_PLUGINS_SH" || true
  fi
fi

# 6. Crear ~/.zshrc
log "Creando .zshrc..."
if [ -f "$ZSHRC_PATH" ]; then
  cp "$ZSHRC_PATH" "$ZSHRC_PATH.backup.$(date +%Y%m%d%H%M%S)"
  log "Backup de .zshrc creado en $ZSHRC_PATH.backup.*"
fi

# Usar heredoc con comillas simples para evitar expansión de variables
cat > "$ZSHRC_PATH" << 'ZSHRC'
# ============================================================================
# ZSH Configuration - Generado por setup.sh
# ============================================================================

# Salir si no estamos en zsh (evitar sourcing desde bash)
if [[ -z "${ZSH_VERSION:-}" ]]; then
  echo "Este archivo es para zsh; ejecutá 'exec zsh' o 'zsh -l' en lugar de 'source ~/.zshrc' desde bash."
  return 0 2>/dev/null || exit 0
fi

# ============================================================================
# PATH MANAGEMENT - Usando typeset -U para evitar duplicados automáticamente
# ============================================================================
typeset -U path PATH

# Preservar el PATH existente (de .bashrc, /etc/environment, etc.) y agregar rutas custom
# El array path está vinculado a PATH; modificar uno actualiza el otro
path=(
  "$HOME/.local/bin"
  "$HOME/.antidote"
  "$HOME/.opencode/bin"
  /usr/local/sbin
  /usr/local/bin
  /usr/sbin
  /usr/bin
  /sbin
  /bin
  $path
)

# Agregar rutas de WSL si existen
if [[ -d "/mnt/c/Windows/System32" ]]; then
  path+=(
    "/mnt/c/Windows/System32"
    "/mnt/c/Windows"
    "/mnt/c/Program Files"
    "/mnt/c/Program Files (x86)"
  )
fi

export PATH

# ============================================================================
# HISTORY CONFIGURATION
# ============================================================================
HISTSIZE=10000
SAVEHIST=10000
HISTFILE="${HOME}/.zsh_history"
HISTTIMEFORMAT="[%F %T] "

setopt HIST_IGNORE_ALL_DUPS    # No guardar duplicados
setopt SHARE_HISTORY           # Compartir historial entre sesiones
setopt HIST_EXPIRE_DUPS_FIRST  # Expirar duplicados primero
setopt INC_APPEND_HISTORY      # Agregar comandos inmediatamente
setopt HIST_REDUCE_BLANKS      # Eliminar espacios extra
setopt HIST_VERIFY             # No ejecutar comando del historial directamente

# ============================================================================
# ZSH OPTIONS
# ============================================================================
setopt AUTO_CD                 # cd implícito al escribir nombre de directorio
setopt GLOB_DOTS               # Incluir dotfiles en glob
setopt EXTENDED_GLOB           # Patrones de glob extendidos
setopt CORRECT                 # Sugerir correcciones de comandos
setopt NO_BEEP                 # Sin beeps molestos
setopt INTERACTIVE_COMMENTS    # Permitir comentarios en modo interactivo

# ============================================================================
# COMPLETION SYSTEM
# ============================================================================
autoload -Uz compinit
# Regenerar completions solo una vez al día para mejorar startup time
if [[ -n ${ZDOTDIR:-$HOME}/.zcompdump(#qN.mh+24) ]]; then
  compinit
else
  compinit -C
fi

# Configuración de completions
zstyle ':completion:*' menu select
zstyle ':completion:*' matcher-list 'm:{a-zA-Z}={A-Za-z}' # Case insensitive
zstyle ':completion:*' list-colors "${(s.:.)LS_COLORS}"
zstyle ':completion:*' group-name ''
zstyle ':completion:*:descriptions' format '%F{yellow}-- %d --%f'
zstyle ':completion:*:warnings' format '%F{red}No matches found%f'

# ============================================================================
# ALIASES - General
# ============================================================================
alias ll='ls -lhv --color=auto'
alias la='ls -lavh --color=auto'
alias l='ls -lavh --color=auto'
alias ls='ls --color=auto'
alias ..='cd ..'
alias ...='cd ../..'
alias ....='cd ../../..'
alias cls='clear'
alias mkdir='mkdir -pv'
alias grep='grep --color=auto'
alias fgrep='fgrep --color=auto'
alias egrep='egrep --color=auto'
alias diff='diff --color=auto'
alias tailf='tail -f'
alias du='du -h'
alias df='df -h'
alias free='free -h'
alias h='history'
alias hh='history 1'
alias path='echo -e ${PATH//:/\\n}'  # Mostrar PATH legible

# ============================================================================
# ALIASES - Git
# ============================================================================
if command -v git &>/dev/null; then
  alias g='git'
  alias gs='git status'
  alias gd='git diff'
  alias gds='git diff --staged'
  alias gc='git commit'
  alias gca='git commit -a'
  alias gcm='git commit -m'
  alias gco='git checkout'
  alias gb='git branch'
  alias gl='git log --oneline --graph --decorate'
  alias gla='git log --oneline --graph --decorate --all'
  alias gpull='git pull'
  alias gpush='git push'
  alias gf='git fetch'
  alias gst='git stash'
  alias gstp='git stash pop'
fi

# ============================================================================
# ALIASES - Kubectl
# ============================================================================
if command -v kubectl &>/dev/null; then
  alias k='kubectl'
  alias kgp='kubectl get pods'
  alias kgpa='kubectl get pods -A'
  alias kgs='kubectl get svc'
  alias kgd='kubectl get deployments'
  alias kd='kubectl describe'
  alias kl='kubectl logs'
  alias klf='kubectl logs -f'
  alias kex='kubectl exec -it'
fi

# ============================================================================
# ALIASES - Systemctl
# ============================================================================
if command -v systemctl &>/dev/null; then
  alias sc='sudo systemctl'
  alias scs='systemctl status'
  alias scstop='sudo systemctl stop'
  alias scstart='sudo systemctl start'
  alias scr='sudo systemctl restart'
  alias sce='sudo systemctl enable'
  alias scd='sudo systemctl disable'
fi

# ============================================================================
# ALIASES - Docker
# ============================================================================
if command -v docker &>/dev/null; then
  alias dps='docker ps --format "table {{.Names}}\t{{.Image}}\t{{.Status}}\t{{.Ports}}"'
  alias dpa='docker ps -a --format "table {{.Names}}\t{{.Image}}\t{{.Status}}\t{{.Ports}}"'
  alias dstats='docker stats --format "table {{.Name}}\t{{.CPUPerc}}\t{{.MemUsage}}\t{{.MemPerc}}\t{{.NetIO}}\t{{.BlockIO}}"'
  alias dimg='docker images --format "table {{.Repository}}\t{{.Tag}}\t{{.Size}}\t{{.ID}}"'
  alias dvol='docker volume ls --format "table {{.Driver}}\t{{.Name}}"'
  alias dnet='docker network ls --format "table {{.Driver}}\t{{.Scope}}\t{{.Name}}"'
  alias dex='docker exec -it'
  alias dlogs='docker logs -f'
  alias dprune='docker system prune -af'
fi

# ============================================================================
# ENVIRONMENT VARIABLES
# ============================================================================
export LESS='-R --mouse'
export LESSOPEN='| highlight -O ansi %s 2>/dev/null'
export EDITOR="${EDITOR:-nvim}"
export VISUAL="${VISUAL:-nvim}"
export PAGER='less'

# LS_COLORS
if command -v dircolors &>/dev/null; then
  eval "$(dircolors -b)"
fi

# ============================================================================
# INTEGRATIONS - z.sh (navegación rápida)
# ============================================================================
[[ -f ~/.z.sh ]] && source ~/.z.sh

# ============================================================================
# INTEGRATIONS - fzf
# ============================================================================
if command -v fzf &>/dev/null; then
  [[ -f ~/.fzf.zsh ]] && source ~/.fzf.zsh
  export FZF_DEFAULT_OPTS='--height 40% --layout=reverse --border'
fi

# ============================================================================
# ANTIDOTE PLUGIN MANAGER
# ============================================================================
if [[ -d "$HOME/.antidote" ]]; then
  source "$HOME/.antidote/antidote.zsh" 2>/dev/null || true
  if [[ -f "$HOME/.zsh_plugins.sh" ]]; then
    source "$HOME/.zsh_plugins.sh" 2>/dev/null || true
  elif [[ -f "$HOME/.zsh_plugins.txt" ]]; then
    # Generar bundle si no existe
    antidote bundle < "$HOME/.zsh_plugins.txt" > "$HOME/.zsh_plugins.sh" 2>/dev/null
    source "$HOME/.zsh_plugins.sh" 2>/dev/null || true
  fi
fi

# ============================================================================
# STARSHIP PROMPT
# ============================================================================
if command -v starship &>/dev/null; then
  eval "$(starship init zsh)"
fi

# ============================================================================
# ZSH-AUTOSUGGESTIONS CONFIG
# ============================================================================
ZSH_AUTOSUGGEST_STRATEGY=(history completion)
ZSH_AUTOSUGGEST_HIGHLIGHT_STYLE='fg=8'
ZSH_AUTOSUGGEST_BUFFER_MAX_SIZE=20

# ============================================================================
# USEFUL FUNCTIONS
# ============================================================================

# Crear directorio y entrar
mkcd() {
  mkdir -p "$1" && cd "$1"
}

# Extraer archivos comprimidos
extract() {
  if [[ ! -f "$1" ]]; then
    echo "Error: '$1' no es un archivo válido"
    return 1
  fi
  case "$1" in
    *.tar.bz2) tar xjf "$1" ;;
    *.tar.gz)  tar xzf "$1" ;;
    *.tar.xz)  tar xJf "$1" ;;
    *.bz2)     bunzip2 "$1" ;;
    *.rar)     unrar e "$1" ;;
    *.gz)      gunzip "$1" ;;
    *.tar)     tar xf "$1" ;;
    *.tbz2)    tar xjf "$1" ;;
    *.tgz)     tar xzf "$1" ;;
    *.zip)     unzip "$1" ;;
    *.Z)       uncompress "$1" ;;
    *.7z)      7z x "$1" ;;
    *.zst)     unzstd "$1" ;;
    *)         echo "No sé cómo extraer: '$1'" ;;
  esac
}

# Búsqueda interactiva en historial con fzf
fh() {
  if ! command -v fzf &>/dev/null; then
    echo "fzf no está instalado"
    return 1
  fi
  local selection
  selection=$(fc -rln 1 | fzf --height 40% --reverse --preview 'echo {}')
  if [[ -n "$selection" ]]; then
    print -z "$selection"
  fi
}

# Mostrar los N procesos que más memoria usan
topmem() {
  ps aux --sort=-%mem | head -n "${1:-11}"
}

# Mostrar los N procesos que más CPU usan
topcpu() {
  ps aux --sort=-%cpu | head -n "${1:-11}"
}

# Backup rápido de un archivo
backup() {
  cp "$1" "$1.backup.$(date +%Y%m%d%H%M%S)"
}

# ============================================================================
# LOCAL CUSTOMIZATIONS (cargar al final para override)
# ============================================================================
[[ -f ~/.zshrc.local ]] && source ~/.zshrc.local
ZSHRC

# Establecer permisos correctos
chown "$TARGET_USER":"$TARGET_USER" "$ZSHRC_PATH" >/dev/null 2>&1 || true
chmod 644 "$ZSHRC_PATH"

# 7. Crear ~/.config/starship.toml
log "Creando configuración de starship (ligera para WSL)..."
mkdir -p "$STARSHIP_CONFIG_DIR"
chown "$TARGET_USER":"$TARGET_USER" "$STARSHIP_CONFIG_DIR" >/dev/null 2>&1 || true
cat > "$STARSHIP_CONFIG_DIR/starship.toml" << 'STARSHIP'
"$schema" = 'https://starship.rs/config-schema.json'

format = """
$username\
$hostname\
$directory\
$git_branch\
$git_status\
$cmd_duration\
$line_break\
$character"""

[username]
show_always = true
style_user = "bold green"
style_root = "bold red"

[hostname]
ssh_only = false
style = "bold dimmed green"

[directory]
style = "cyan bold"
truncation_length = 3
truncate_to_repo = true
read_only = " 🔒"
read_only_style = "red"

[git_branch]
symbol = "🌱 "
style = "green bold"
truncation_length = 20

[git_status]
style = "green"
conflicted = "⚡"
ahead = "⇡${count}"
behind = "⇣${count}"
diverged = "⇕⇡${ahead_count}⇣${behind_count}"
untracked = "?${count}"
stashed = "📦"
modified = "!${count}"
staged = "+${count}"
renamed = "»${count}"
deleted = "✘${count}"

[cmd_duration]
min_time = 2000
style = "bold yellow"
format = "took [$duration]($style) "

[time]
disabled = true
format = "[$time]($style) "
style = "dimmed white"
time_format = "%H:%M"

[character]
success_symbol = "[➜](bold green)"
error_symbol = "[✗](bold red)"
STARSHIP

chown "$TARGET_USER":"$TARGET_USER" "$STARSHIP_CONFIG_DIR/starship.toml" >/dev/null 2>&1 || true

log "¡Configuración completa!"
echo ""
echo "Para usar zsh como shell por defecto:"
echo "  1. Ejecutá: chsh -s \$(which zsh)"
echo "  2. Cerrá y reabrí la terminal"
echo ""
echo "O para probar sin cambiar el default:"
echo "  Ejecutá: exec zsh  (o 'zsh -l') — NO uses 'source ~/.zshrc' desde bash"
echo ""
echo "NOTA: Para ver los iconos de starship, necesitás una Nerd Font."
echo "      Descargá CaskaydiaCove Nerd Font desde:"
echo "      https://github.com/ryanoasis/nerd-fonts/releases"
echo ""
if [ "$FULL" -eq 1 ]; then
  echo "INFO: Se usó configuración completa (incluye syntax-highlighting)."
else
  echo "INFO: Se usó configuración ligera (sin syntax-highlighting)"
  echo "      para mejor rendimiento en WSL2."
fi
