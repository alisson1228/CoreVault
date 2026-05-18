#!/usr/bin/env bash

function install_base_packages() {
    log "Instalando pacotes base (Arch Linux)..."
    sudo pacman -Sy --noconfirm \
        curl \
        wget \
        git \
        unzip \
        zip \
        base-devel \
        zsh \
        htop \
        tree
    
    log "✓ Pacotes base instalados com sucesso"
}

function install_docker() {
    log "Instalando Docker..."
    sudo pacman -Sy --noconfirm \
        docker \
        docker-compose

    sudo systemctl enable docker
    sudo systemctl start docker

    sudo usermod -aG docker $USER
    
    log "✓ Docker instalado e configurado"
}

function install_vscode() {
    log "Instalando VS Code..."
    sudo pacman -Sy --noconfirm code
    
    log "✓ VS Code instalado com sucesso"
}