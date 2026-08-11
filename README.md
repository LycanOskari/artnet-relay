# ArtNet P2P — Relay GUN.js en Render (gratis, sin tarjeta)

Mismo relay de siempre (`index.js` no cambia). Render es distinto a Oracle/GCP:
no es una VM que tú administras, es una plataforma que toma tu código directo
de un repositorio de GitHub y lo corre por ti — no necesitas SSH, systemd, ni
abrir firewalls a mano. Por eso `deploy/install.sh` y `deploy/artnet-relay.service`
**no se usan en esta guía** (son para Oracle/GCP, ver esos README si algún día vuelves ahí).

**Lo único a tener en cuenta:** el plan gratis "duerme" el servicio tras 15 min
sin tráfico, y tarda ~1 min en despertar con la siguiente conexión. Al final
de esta guía te dejo una forma opcional de minimizar eso.

---

## Paso 1 — Sube el proyecto a GitHub

Render despliega leyendo un repositorio de GitHub, así que primero el código tiene que vivir ahí.

**Si nunca has usado GitHub:**
1. Crea una cuenta gratis en [github.com](https://github.com).
2. Click en el botón verde **"New"** (o el ícono `+` arriba a la derecha → "New repository").
3. Name: `artnet-relay` → déjalo **Public** o **Private** (cualquiera funciona con Render, ambos son gratis) → **Create repository**.
4. En la página del repo recién creado, verás un link tipo **"uploading an existing file"** — click ahí.
5. Arrastra **todos los archivos** de la carpeta `artnet-relay` (menos `node_modules` y `data` si los llegaste a generar corriendo el relay en tu PC) directo al navegador.
6. Baja y dale **"Commit changes"**.

**Si ya usas git normalmente**, desde la carpeta `artnet-relay`:
```bash
git init
git add .
git commit -m "relay inicial"
git branch -M main
git remote add origin https://github.com/TU_USUARIO/artnet-relay.git
git push -u origin main
```

## Paso 2 — Crear cuenta en Render y conectar el repo

1. Entra a [render.com](https://render.com) → **"Get Started"** → regístrate con tu cuenta de GitHub (así quedan conectados automáticamente, sin pasos extra). No pide tarjeta para el plan gratis.
2. En el dashboard → **New +** (arriba a la derecha) → **Web Service**.
3. Te va a mostrar tus repos de GitHub — busca `artnet-relay` y dale **Connect**.
   - Si no aparece, click en "Configure account" y dale permiso a Render de ver ese repositorio.

## Paso 3 — Configurar el servicio

Render detecta que es Node.js casi solo, pero confirma estos campos:

- **Name**: `artnet-relay` (esto define tu URL final, ej. `artnet-relay.onrender.com`)
- **Region**: la que esté más cerca — Oregon (US West) suele ser la de menor latencia desde México.
- **Branch**: `main`
- **Root Directory**: déjalo vacío
- **Runtime**: `Node`
- **Build Command**: `npm install`
- **Start Command**: `npm start`
- **Instance Type**: **Free**

Baja hasta el final y click **"Create Web Service"**.

## Paso 4 — Esperar el primer deploy

Vas a ver una consola de logs en vivo — tarda 1-3 minutos la primera vez.
Busca una línea que diga algo como `Relay ArtNet P2P escuchando en el puerto...`
— cuando aparece esa línea (y arriba cambia a **"Live"** en verde), ya está listo.

Si algo falla, el error va a estar en esos mismos logs — cópiamelo y lo revisamos.

## Paso 5 — Confirmar que funciona

Arriba de la página del servicio, Render te muestra tu URL pública, algo como:
```
https://artnet-relay.onrender.com
```

Ábrela en el navegador agregando `/health` al final:
```
https://artnet-relay.onrender.com/health
```

Debería responder: `ArtNet P2P relay activo. Endpoint GUN en /gun`

## Paso 6 — Conectar la app Android

En `app/src/main/assets/gun_bridge.html`:

```js
const PEERS = ['https://artnet-relay.onrender.com/gun'];
```

(nota: aquí sí usa `https://`, a diferencia de Oracle/GCP que usaban `http://` — Render ya te da HTTPS gratis de fábrica).

Reconstruye la app e instálala.

---

## Opcional — reducir el "cold start" de 1 minuto

El plan gratis de Render se duerme sin tráfico. Un truco común (no infalible,
pero ayuda mucho): un servicio externo gratis como [UptimeRobot](https://uptimerobot.com)
que le hace ping a tu `/health` cada 5 minutos — mientras haya tráfico
constante, Render no lo duerme. Es opcional, la app funciona sin esto, solo
que la primera conexión del día puede tardar ese minuto extra.

## Actualizar el código más adelante

Cada vez que hagas `git push` a la rama `main`, Render vuelve a desplegar
automáticamente solo — no hay que repetir ningún paso manual.
