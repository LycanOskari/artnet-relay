# ArtNet P2P — Relay GUN.js en Oracle Cloud (Always Free)

Esta carpeta ya está lista para desplegarse en una VM de Oracle Cloud, con un
script que instala todo automáticamente y deja el relay corriendo como
servicio del sistema (sobrevive reinicios y a que cierres la sesión SSH).

Reemplaza a los peers públicos caídos (`gun-manhattan.herokuapp.com`, `peer.wallie.io`).

---

## Paso 1 — Crear la VM en Oracle Cloud

1. Entra a [cloud.oracle.com](https://cloud.oracle.com) y crea una cuenta si no tienes.
   Piden tarjeta para verificar identidad, pero **no cobra nada mientras te
   quedes dentro de los límites "Always Free"** — los que vamos a usar aquí.
2. En el menú ☰ (arriba a la izquierda) → **Compute** → **Instances** → **Create instance**.
3. Configura:
   - **Name**: `artnet-relay`
   - **Image**: Canonical Ubuntu (la versión que venga por defecto está bien; si no dice Ubuntu, click en "Change image" y elígela).
   - **Shape**: click en "Change shape" → pestaña **Ampere** → `VM.Standard.A1.Flex` — vas a ver una etiqueta **"Always Free eligible"**. Déjalo en 1 OCPU / 6GB si te da esa opción (alcanza de sobra para el relay).
   - **Add SSH keys**: elige **"Generate a key pair for me"** y dale **Download private key** — ese archivo `.key` es tu única forma de entrar después, guárdalo bien (no se puede volver a descargar).
   - El resto déjalo con los valores por defecto (crea una red/VCN nueva automáticamente si es tu primera instancia).
4. Click **Create**. Espera a que el estado pase de "Provisioning" a **"Running"** (1-2 min).
5. En la página de detalles de la instancia, copia la **Public IP Address** — la vas a necesitar varias veces.

## Paso 2 — Abrir el puerto en el firewall de Oracle (paso que la gente se salta y después no entiende por qué no conecta)

Oracle bloquea todo el tráfico entrante por defecto, aparte del firewall normal de Ubuntu. Hay que abrir el puerto en **dos lugares** — este es el de Oracle:

1. En la página de tu instancia, busca la sección **Primary VNIC** → click en el link de la **Subnet**.
2. Ahí, click en la **Security List** asociada (algo como "Default Security List for vcn-...").
3. **Add Ingress Rules**:
   - Source CIDR: `0.0.0.0/0`
   - IP Protocol: `TCP`
   - Destination Port Range: `8765`
4. **Add Ingress Rules** para guardar.

(`0.0.0.0/0` significa "cualquiera en internet puede intentar tocar ese puerto" — es necesario para que los celulares de tus usuarios lleguen a él, no es un error.)

## Paso 3 — Conectarte por SSH

**Mac / Linux / Windows con PowerShell moderno** (Windows 10+ ya trae `ssh`):

```bash
chmod 400 ruta/a/tu-llave.key
ssh -i ruta/a/tu-llave.key ubuntu@TU_IP_PUBLICA
```

**Windows con PuTTY** (si prefieres): convierte el `.key` a `.ppk` con PuTTYgen (botón "Load", selecciona el .key, luego "Save private key"), y conéctate con `ubuntu@TU_IP_PUBLICA` usando ese `.ppk` en la sección Connection → SSH → Auth.

Si es la primera vez que te conectas te va a preguntar si confías en el host — responde `yes`.

## Paso 4 — Subir esta carpeta al servidor

Desde tu computadora, en **otra terminal** (deja la de SSH abierta):

```bash
scp -i ruta/a/tu-llave.key -r artnet-relay ubuntu@TU_IP_PUBLICA:~/artnet-relay
```

## Paso 5 — Instalar y arrancar el relay

De vuelta en la terminal SSH (conectado a la VM):

```bash
cd ~/artnet-relay
chmod +x deploy/install.sh
./deploy/install.sh
```

Esto instala Node.js si hace falta, copia la app a `/opt/artnet-relay`, instala
dependencias, configura el servicio (`systemd`) para que arranque solo y se
reinicie si algo falla, y abre el puerto en el firewall de la VM. Al final
imprime los comandos para revisar el estado.

## Paso 6 — Confirmar que funciona

Desde dentro de la VM:
```bash
curl http://localhost:8765/health
```

Desde **fuera** (tu compu, o el navegador del celular) — esta es la prueba que importa de verdad:
```
http://TU_IP_PUBLICA:8765/health
```

Deberías ver: `ArtNet P2P relay activo. Endpoint GUN en /gun`

Si responde en local pero **no** desde afuera → seguro te falta el Paso 2 (Security List de Oracle).

## Paso 7 — Conectar la app Android

En `app/src/main/assets/gun_bridge.html`, cambia:

```js
const PEERS = [];
```

por:

```js
const PEERS = ['http://TU_IP_PUBLICA:8765/gun'];
```

Reconstruye la app e instálala. Con el relay corriendo 24/7, dos celulares
distintos ya deberían verse entre sí sin importar si tu PC está prendida.

---

## Comandos útiles después de instalado

```bash
sudo systemctl status artnet-relay      # ver si está corriendo
sudo systemctl restart artnet-relay     # reiniciarlo
sudo journalctl -u artnet-relay -f      # ver logs en vivo
```

## Actualizar el código más adelante

```bash
scp -i tu-llave.key -r artnet-relay ubuntu@TU_IP_PUBLICA:~/artnet-relay
ssh -i tu-llave.key ubuntu@TU_IP_PUBLICA "cd ~/artnet-relay && ./deploy/install.sh"
```

## Nota sobre HTTPS/WSS (opcional, más adelante)

Ahora mismo el relay habla `http://` / `ws://` sin cifrar — funciona bien para
probar, pero lo ideal a futuro es ponerle un dominio + certificado gratis
(por ejemplo con [Caddy](https://caddyserver.com/), que renueva Let's Encrypt
solo) para tener `https://`/`wss://`. No es necesario para arrancar; lo vemos
cuando llegues ahí.
