#!/usr/bin/env bash

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LOG_DIR="$HOME/.corevault/logs"
LOG_FILE="$LOG_DIR/corevault_$(date +%Y%m%d_%H%M%S).log"

# Criar diretório de logs
mkdir -p "$LOG_DIR"

# Configurar logging: redirecionar stdout e stderr para o arquivo e console
exec > >(tee -a "$LOG_FILE")
exec 2>&1

# Função para tratamento de erros
function error_handler() {
    local EXIT_CODE=$1
    local LINE_NUM=$2
    echo ""
    echo "╔════════════════════════════════════════════════════════╗"
    echo "║           ❌ ERRO NA EXECUÇÃO DO SCRIPT              ║"
    echo "╚════════════════════════════════════════════════════════╝"
    echo "Linha: $LINE_NUM"
    echo "Código de saída: $EXIT_CODE"
    echo "Log completo: $LOG_FILE"
    echo ""
}

trap 'error_handler $? $LINENO' ERR

source "$SCRIPT_DIR/lib/common.sh"

echo "═══════════════════════════════════════════════════════════"
echo "🚀 CoreVault - Sistema de Configuração Automática"
echo "═══════════════════════════════════════════════════════════"
echo "Log: $LOG_FILE"
echo ""

detect_distro

case "$DISTRO" in
    ubuntu|debian)
        source "$SCRIPT_DIR/lib/ubuntu.sh"
        ;;

    fedora)
        source "$SCRIPT_DIR/lib/fedora.sh"
        ;;

    arch)
        source "$SCRIPT_DIR/lib/arch.sh"
        ;;

    *)
        echo "Distro não suportada: $DISTRO"
        exit 1
        ;;
esac

setup_storage

install_base_packages

setup_git
setup_ssh
setup_projects
setup_zsh

install_docker
setup_docker_data_root

install_node
install_pnpm
install_vscode
install_vscode_extensions

finish_message