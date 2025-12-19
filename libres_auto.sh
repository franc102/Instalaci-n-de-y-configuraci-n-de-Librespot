#!/bin/bash
# Script de instalación y configuración de librespot
# Ejecutar como usuario normal (NO usar sudo bash)

set -e

echo "=============================="
echo "Cambia la contraseña fuera de este script"
echo "=============================="
sleep 5

echo "=============================="
echo "Bienvenido, por favor ingresa el nombre del dispositivo (Spotify)"
echo "=============================="
read nombre

if [ -z "$nombre" ]; then
    echo "Error: Debes ingresar un nombre"
    exit 1
fi

# -------------------------------
# Función: instalar librespot
# -------------------------------
instalacion_librespot() {

    echo "=============================="
    echo "Actualizando sistema..."
    echo "=============================="
    sudo apt-get update -y
    sudo apt-get upgrade -y

    echo "=============================="
    echo "Instalando dependencias..."
    echo "=============================="
    sudo apt-get install -y \
        build-essential \
        libasound2-dev \
        pkg-config \
        git \
        curl

    echo "=============================="
    echo "Instalando Rust (si no existe)..."
    echo "=============================="

    if [ ! -f "$HOME/.cargo/env" ]; then
        curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh -s -- -y
    fi

    source "$HOME/.cargo/env"

    echo "=============================="
    echo "Clonando librespot..."
    echo "=============================="

    cd "$HOME"
    if [ ! -d "librespot" ]; then
        git clone https://github.com/librespot-org/librespot.git
    fi

    sudo chown -R "$USER:$USER" "$HOME/librespot"

    echo "=============================="
    echo "Compilando librespot (ALSA)..."
    echo "=============================="

    cd "$HOME/librespot"
    cargo clean
    cargo build --release --features "alsa-backend"

    echo "=============================="
    echo "Instalando binario..."
    echo "=============================="

    sudo systemctl stop librespot 2>/dev/null || true
    sudo install -m 755 target/release/librespot /usr/local/bin/librespot
}

# -------------------------------
# Función: crear servicio systemd
# -------------------------------
crear_servicio() {

    echo "=============================="
    echo "Creando servicio systemd..."
    echo "=============================="

    sudo tee /etc/systemd/system/librespot.service > /dev/null << EOF
[Unit]
Description=Librespot Spotify Connect
After=network.target sound.target

[Service]
ExecStart=/usr/local/bin/librespot \\
  --name "$nombre" \\
  --backend alsa \\
  --device hw:0,0 \\
  --bitrate 320
Restart=always
User=orangepi
Group=audio

[Install]
WantedBy=multi-user.target
EOF

    sudo systemctl daemon-reload
    sudo systemctl enable librespot
    sudo systemctl restart librespot
}

# -------------------------------
# Función: crear comando status
# -------------------------------
crear_status() {

    echo "=============================="
    echo "Creando comando 'status'..."
    echo "=============================="

    sudo tee /usr/local/bin/status > /dev/null << 'EOF'
#!/bin/bash
systemctl status librespot --no-pager
EOF

    sudo chmod +x /usr/local/bin/status
}

# -------------------------------
# EJECUCIÓN
# -------------------------------
echo "=============================="
echo "Por favor espera... cargando configuración"
echo "=============================="

instalacion_librespot
crear_servicio
crear_status

echo "=============================="
echo "Sistema configurado correctamente ✅"
echo "Dispositivo Spotify: $nombre"
echo "Usa el comando: status"
echo "Reiniciando en 10 segundos..."
echo "Ctrl+C para cancelar"
echo "=============================="

sleep 10
sudo reboot
