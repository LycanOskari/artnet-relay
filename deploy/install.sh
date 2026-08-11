#!/usr/bin/env bash
# Instala y deja corriendo el relay ArtNet P2P como servicio del sistema.
# Corre esto DESDE DENTRO de la VM de Oracle, parado en la carpeta artnet-relay/
# (ver README.md para cómo subir la carpeta y conectarte por SSH primero).
set -e

APP_DIR="/opt/artnet-relay"
PORT="${PORT:-8765}"
SERVICE_NAME="artnet-relay"

echo "== 1/5 Instalando Node.js (si hace falta) =="
if ! command -v node &> /dev/null; then
  curl -fsSL https://deb.nodesource.com/setup_20.x | sudo -E bash -
  sudo apt-get install -y nodejs
else
  echo "Node.js ya está instalado: $(node -v)"
fi

echo "== 2/5 Copiando la app a $APP_DIR =="
sudo mkdir -p "$APP_DIR"
sudo cp -r ./* "$APP_DIR"/
cd "$APP_DIR"

echo "== 3/5 Instalando dependencias =="
sudo npm install --omit=dev

echo "== 4/5 Configurando el servicio systemd (para que sobreviva reinicios) =="
sudo cp "$APP_DIR/deploy/artnet-relay.service" /etc/systemd/system/artnet-relay.service
sudo systemctl daemon-reload
sudo systemctl enable "$SERVICE_NAME"
sudo systemctl restart "$SERVICE_NAME"

echo "== 5/5 Abriendo el puerto $PORT en el firewall del sistema operativo =="
if command -v ufw &> /dev/null; then
  sudo ufw allow "$PORT"/tcp || true
fi
sudo iptables -I INPUT -p tcp --dport "$PORT" -j ACCEPT || true
if command -v netfilter-persistent &> /dev/null; then
  sudo netfilter-persistent save || true
fi

echo ""
echo "Listo."
echo "Estado del servicio:   sudo systemctl status $SERVICE_NAME"
echo "Logs en vivo:          sudo journalctl -u $SERVICE_NAME -f"
echo "Prueba local:          curl http://localhost:$PORT/health"
echo ""
echo "IMPORTANTE: esto abre el firewall DENTRO de la VM. Todavía falta abrir"
echo "el puerto $PORT en la Security List de Oracle Cloud desde su consola web"
echo "-- eso no lo puede hacer este script. Ver paso 2 del README.md."
