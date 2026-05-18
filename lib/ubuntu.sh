#!/usr/bin/env bash

function install_base_packages() {
    log "Instalando pacotes base (Ubuntu/Debian)..."
    sudo apt update

    sudo apt install -y \
        curl \
        wget \
        git \
        unzip \
        zip \
        build-essential \
        ca-certificates \
        software-properties-common \
        apt-transport-https \
        gnupg \
        zsh \
        htop \
        tree
    
    log "✓ Pacotes base instalados com sucesso"
}

function install_docker() {
    log "Instalando Docker..."
    curl -fsSL https://download.docker.com/linux/ubuntu/gpg | \
        sudo gpg --dearmor -o /usr/share/keyrings/docker.gpg

    echo \
      "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/docker.gpg] \
      https://download.docker.com/linux/ubuntu \
      $(lsb_release -cs) stable" | \
      sudo tee /etc/apt/sources.list.d/docker.list > /dev/null

    sudo apt update

    sudo apt install -y \
        docker-ce \
        docker-ce-cli \
        containerd.io \
        docker-buildx-plugin \
        docker-compose-plugin

    sudo usermod -aG docker $USER

    sudo systemctl enable docker
    sudo systemctl start docker
    
    log "✓ Docker instalado e configurado"
}

function install_vscode() {
    log "Instalando VS Code..."
    wget -qO- https://packages.microsoft.com/keys/microsoft.asc | \
        gpg --dearmor > packages.microsoft.gpg

    sudo install -D -o root -g root -m 644 packages.microsoft.gpg \
        /usr/share/keyrings/packages.microsoft.gpg

    sudo sh -c 'echo "deb [arch=amd64 signed-by=/usr/share/keyrings/packages.microsoft.gpg] https://packages.microsoft.com/repos/code stable main" > /etc/apt/sources.list.d/vscode.list'

    sudo apt update

    sudo apt install -y code
    
    log "✓ VS Code instalado com sucesso"
}