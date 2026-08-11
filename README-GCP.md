# ArtNet P2P — Relay GUN.js en Google Cloud (Always Free)

Mismo relay, mismo código (`index.js`, `deploy/install.sh` no cambian) — solo
cambia dónde lo corremos. Esta guía usa el `e2-micro`, la VM gratis para
siempre de Google Cloud.

> Si en algún momento quieres retomar Oracle, las instrucciones viejas siguen
> en `README-ORACLE.md`.

---

## Paso 1 — Crear la VM

1. Entra a [console.cloud.google.com](https://console.cloud.google.com) y crea una cuenta si no tienes (pide tarjeta para verificar, no cobra mientras te quedes en la capa "Always Free").
2. Crea un proyecto nuevo si te lo pide (arriba a la izquierda, selector de proyecto → "New Project").
3. Menú ☰ → **Compute Engine** → **VM instances** → **Create Instance**.
4. Configura:
   - **Name**: `artnet-relay`
   - **Region**: `us-central1` (tiene que ser esta, `us-west1` o `us-east1` — cualquier otra región te va a cobrar).
   - **Zone**: cualquiera de esa región está bien (ej. `us-central1-a`).
   - **Machine type**: busca `e2-micro` (dentro de la familia "E2").
   - **Boot disk**: click "Change" → Operating System: **Ubuntu** → Version: **Ubuntu 24.04 LTS** → tamaño 30GB (el máximo gratis) → Select.
   - **Firewall**: marca las casillas **"Allow HTTP traffic"** y **"Allow HTTPS traffic"** (no abren nuestro puerto todavía, pero no está de más).
   - **Networking** → despliega esa sección → campo **"Network tags"** → escribe `artnet-relay` y presiona Enter (lo vamos a usar en el Paso 2).
5. Click **Create**. En unos segundos el estado pasa a verde/running y aparece su **IP externa** en la lista de VM instances — cópiala.

## Paso 2 — Abrir el puerto en el firewall de GCP

Igual que con Oracle, hay un firewall de la nube aparte del de Ubuntu.

1. Menú ☰ → **VPC network** → **Firewall**.
2. **Create Firewall Rule**.
3. Configura:
   - **Name**: `allow-artnet-relay`
   - **Network**: `default`
   - **Direction of traffic**: Ingress
   - **Targets**: "Specified target tags" → **Target tags**: `artnet-relay` (el mismo que pusiste en el Paso 1)
   - **Source IPv4 ranges**: `0.0.0.0/0`
   - **Protocols and ports**: marca "TCP" y escribe `8765`
4. **Create**.

## Paso 3 — Conectarte por SSH (sin llaves, desde el navegador)

En la lista de **VM instances**, busca tu `artnet-relay` y click en el botón **SSH** que aparece a la derecha — abre una terminal directo en el navegador, ya autenticada. No necesitas descargar ni configurar ninguna llave.

## Paso 4 — Subir el proyecto al servidor

Esa terminal SSH del navegador también sirve para subir archivos:

- Arriba a la derecha de la ventana de SSH hay un ícono de engranaje ⚙ → **"Upload file"**.
- Sube el `artnet-relay.zip` completo (comprime la carpeta en tu compu primero).
- En la terminal:
  ```bash
  sudo apt-get install -y unzip
  unzip artnet-relay.zip
  cd artnet-relay
  ```

(Alternativa si prefieres línea de comandos desde tu propia terminal en vez del navegador: `gcloud compute scp --recurse artnet-relay artnet-relay:~/ --zone=us-central1-a`, requiere tener instalado `gcloud` CLI.)

## Paso 5 — Instalar y arrancar el relay

```bash
chmod +x deploy/install.sh
./deploy/install.sh
```

Mismo script de siempre: instala Node.js, copia la app a `/opt/artnet-relay`,
instala dependencias, configura el servicio `systemd` (arranca solo, se
reinicia si falla) y abre el puerto en el firewall del sistema operativo.

## Paso 6 — Confirmar que funciona

Desde la propia VM:
```bash
curl http://localhost:8765/health
```

Desde fuera (tu compu o el navegador del celular) — la prueba que importa:
```
http://TU_IP_EXTERNA:8765/health
```

Debería responder: `ArtNet P2P relay activo. Endpoint GUN en /gun`

Si funciona en local pero no desde afuera → revisa el Paso 2 (falta el network tag en la VM o la regla de firewall).

## Paso 7 — Conectar la app Android

En `app/src/main/assets/gun_bridge.html`:

```js
const PEERS = ['http://TU_IP_EXTERNA:8765/gun'];
```

Reconstruye la app e instálala.

---

## Comandos útiles después de instalado

```bash
sudo systemctl status artnet-relay
sudo systemctl restart artnet-relay
sudo journalctl -u artnet-relay -f
```

## Nota sobre la IP externa

Por defecto GCP asigna una IP **efímera** — cambia si detienes y vuelves a
arrancar la VM (no si solo la reinicias con `sudo reboot`, esa la conserva).
Si vas a estar reiniciando la VM seguido, conviene reservarla como **estática**
(gratis mientras la VM esté corriendo): Menú → VPC network → **IP addresses**
→ busca tu IP → **"Promote to static"**.
