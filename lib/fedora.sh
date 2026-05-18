#!/usr/bin/env bash

function install_base_packages() {
    log "Instalando pacotes base (Fedora)..."
    sudo dnf install -y \
        curl \
        wget \
        git \
        unzip \
        zip \
        gcc \
        gcc-c++ \
        make \
        zsh \
        htop \
        tree
    
    log "✓ Pacotes base instalados com sucesso"
}

function install_docker() {
    log "Instalando Docker..."
    sudo dnf -y install dnf-plugins-core

    sudo dnf config-manager addrepo --from-repofile=https://download.docker.com/linux/fedora/docker-ce.repo

    sudo dnf install -y \
        docker-ce \
        docker-ce-cli \
        containerd.io \
        docker-buildx-plugin \
        docker-compose-plugin

    sudo systemctl enable docker
    sudo systemctl start docker

    sudo usermod -aG docker $USER
    
    log "✓ Docker instalado e configurado"
}

function install_vscode() {
    log "Instalando VS Code..."
    sudo rpm --import https://packages.microsoft.com/keys/microsoft.asc

    echo -e "[code]\nname=Visual Studio Code\nbaseurl=https://packages.microsoft.com/yumrepos/vscode\nenabled=1\ngpgcheck=1\ngpgkey=https://packages.microsoft.com/keys/microsoft.asc" | sudo tee /etc/yum.repos.d/vscode.repo

    sudo dnf check-update || true

    sudo dnf install -y code
    
    log "✓ VS Code instalado com sucesso"
}