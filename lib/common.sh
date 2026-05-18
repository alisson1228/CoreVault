#!/usr/bin/env bash

DADOS_PATH="/dados"
BACKUP_DIR="$HOME/.corevault_backups"

# Função de logging com timestamp
function log() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $*"
}

# Função para fazer backup de arquivo/diretório se existir
function backup_if_exists() {
    local source="$1"
    local name=$(basename "$source")
    
    if [ -e "$source" ] || [ -L "$source" ]; then
        local timestamp=$(date +%Y%m%d_%H%M%S)
        local backup_path="$BACKUP_DIR/$timestamp"
        
        mkdir -p "$backup_path"
        
        if [ -L "$source" ]; then
            # É um symlink: copiar o link
            cp -P "$source" "$backup_path/$name"
        else
            # É arquivo/diretório: copiar com preservação
            cp -a "$source" "$backup_path/$name"
        fi
        
        log "✓ Backup criado: $backup_path/$name"
    fi
}

# Função auxiliar: criar symlink com segurança
function safe_link_dir() {
    local target="$1"
    local link_path="$2"
    
    # Se é um symlink existente e aponta para o alvo correto, não fazer nada
    if [ -L "$link_path" ] && [ "$(readlink "$link_path")" = "$target" ]; then
        log "✓ Symlink já existe e está correto: $link_path -> $target"
        return 0
    fi
    
    # Se existe algo no lugar (arquivo ou diretório), fazer backup
    if [ -e "$link_path" ] || [ -L "$link_path" ]; then
        backup_if_exists "$link_path"
        rm -rf "$link_path"
    fi
    
    # Criar o symlink
    ln -sf "$target" "$link_path"
    log "✓ Symlink criado: $link_path -> $target"
}

function require_command() {
    local cmd="$1"
    if ! command -v "$cmd" >/dev/null 2>&1; then
        echo "❌ ERRO: comando '$cmd' não encontrado"
        exit 1
    fi
}

function get_python_cmd() {
    if command -v python3 >/dev/null 2>&1; then
        echo python3
    elif command -v python >/dev/null 2>&1; then
        echo python
    else
        return 1
    fi
}

function merge_json_file() {
    local file="$1"
    local json="$2"
    local python_cmd

    if ! python_cmd=$(get_python_cmd); then
        log "❌ ERRO: python3 ou python não encontrado para mesclar JSON"
        return 1
    fi

    local merged
    if [ -f "$file" ]; then
        merged=$(printf '%s\n' "$json" | sudo "$python_cmd" - "$file" <<'PY'
import json,sys

from pathlib import Path

def deep_update(target, source):
    for key, value in source.items():
        if key in target and isinstance(target[key], dict) and isinstance(value, dict):
            deep_update(target[key], value)
        else:
            target[key] = value

path = sys.argv[1]
try:
    with open(path, 'r') as f:
        existing = json.load(f)
except (FileNotFoundError, json.JSONDecodeError):
    existing = {}

new = json.loads(sys.stdin.read() or '{}')
deep_update(existing, new)
json.dump(existing, sys.stdout, indent=4)
PY
)
    else
        merged="$json"
    fi

    printf '%s\n' "$merged" | sudo tee "$file" >/dev/null
}

function ask_confirmation() {
    local prompt="$1"
    local answer
    read -p "$prompt [y/N]: " answer
    case "$answer" in
        [Yy]*) return 0 ;; 
        *) return 1 ;;
    esac
}

function list_candidate_partitions() {
    log "Partições candidatas para /dados (não montadas, FS suportado):"
    sudo lsblk -prno NAME,FSTYPE,SIZE,TYPE,UUID,MOUNTPOINT | while read -r name fstype size type uuid mount; do
        [ "$type" = "part" ] || continue
        [ -z "$mount" ] || continue
        case "$fstype" in
            ext4|ext3|btrfs|xfs|ntfs)
                printf "  %s %-5s %8s UUID=%s\n" "$name" "$fstype" "$size" "$uuid"
                ;;
        esac
    done
}

function choose_data_partition() {
    while true; do
        list_candidate_partitions
        echo ""
        read -p "Digite a partição de dados (ex: /dev/sda6): " PARTITION
        if [ ! -b "$PARTITION" ]; then
            log "❌ ERRO: $PARTITION não é um dispositivo de bloco válido"
            continue
        fi

        FSTYPE=$(sudo blkid -s TYPE -o value "$PARTITION")
        case "$FSTYPE" in
            ext4|ext3|btrfs|xfs|ntfs)
                log "✓ Filesystem suportado: $FSTYPE"
                ;;
            swap)
                log "❌ ERRO: Você selecionou uma partição SWAP! Escolha outra."
                continue
                ;;
            *)
                log "❌ AVISO: Filesystem $FSTYPE pode não ser suportado."
                ;;
        esac

        if ask_confirmation "Confirmar montagem de $PARTITION ($FSTYPE) em /dados?"; then
            echo "$PARTITION"
            return 0
        fi
    done
}

function detect_distro() {
    source /etc/os-release
    DISTRO=$ID

    log "Distro detectada: $DISTRO"
}

function setup_storage() {
    log "======================================="
    log "CONFIGURANDO /dados"
    log "======================================="

    # Verificar se já está montado
    if mountpoint -q /dados; then
        log "✓ /dados já está montado em $(df /dados --output=source | tail -1)"
        return 0
    fi

    lsblk -f

    echo ""
    PARTITION=$(choose_data_partition)
    if [ -z "$PARTITION" ]; then
        log "❌ ERRO: não foi escolhida nenhuma partição"
        return 1
    fi

    if [ ! -b "$PARTITION" ]; then
        log "❌ ERRO: $PARTITION não é um dispositivo válido"
        return 1
    fi

    FSTYPE=$(sudo blkid -s TYPE -o value "$PARTITION")
    UUID=$(sudo blkid -s UUID -o value "$PARTITION")

    sudo mkdir -p /dados

    ENTRY="UUID=$UUID /dados $FSTYPE defaults 0 2"

    if ! grep -q "$UUID" /etc/fstab; then
        echo "$ENTRY" | sudo tee -a /etc/fstab
    fi

    sudo mount /dados
    
    if mountpoint -q /dados; then
        log "✓ /dados montado com sucesso"
    else
        log "❌ ERRO: Falha ao montar /dados"
        return 1
    fi
}

function setup_git() {
    log "Configurando Git..."

    backup_if_exists ~/.gitconfig
    safe_link_dir "$DADOS_PATH/dotfiles/git/.gitconfig" ~/.gitconfig
}

function setup_ssh() {
    log "Configurando SSH..."

    backup_if_exists ~/.ssh
    safe_link_dir "$DADOS_PATH/secure/ssh" ~/.ssh

    chmod 700 ~/.ssh
    chmod 600 ~/.ssh/* || true
    chmod 644 ~/.ssh/*.pub || true
}

function setup_projects() {
    log "Configurando projetos..."

    backup_if_exists ~/Projects
    safe_link_dir "$DADOS_PATH/projects" ~/Projects
}

function setup_docker_data_root() {
    log "Configurando Docker data-root..."

    sudo mkdir -p /dados/docker/docker-engine
    sudo mkdir -p /etc/docker

    local docker_config='{"data-root": "/dados/docker/docker-engine"}'
    merge_json_file /etc/docker/daemon.json "$docker_config"

    sudo systemctl restart docker
}
