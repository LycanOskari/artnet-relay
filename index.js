// Relay GUN.js para ARTP2P.
//
// Reemplaza a los peers públicos (gun-manhattan.herokuapp.com, peer.wallie.io)
// que estaban caídos. Un relay solo AYUDA a que dos celulares se encuentren y
// sincronicen — la app sigue siendo P2P: cada usuario guarda su propia copia
// de sus datos en su dispositivo (ver localStorage: true en gun_bridge.html).
// Este servidor no "es dueño" de nada, solo retransmite.
//
// Uso:
//   npm install
//   npm start
//
// La URL que va en PEERS del cliente (gun_bridge.html) es:
//   http://TU_HOST:PUERTO/gun   (o https:// / wss:// según cómo lo expongas)

const http = require('http');
const Gun  = require('gun');

const PORT = process.env.PORT || 8765;

const server = http.createServer((req, res) => {
  // Endpoint simple para confirmar que el relay está vivo (útil para probar
  // desde el navegador y para los health-checks de Render/Oracle).
  if (req.url === '/' || req.url === '/health') {
    res.writeHead(200, { 'Content-Type': 'text/plain; charset=utf-8' });
    res.end('ArtNet P2P relay activo. Endpoint GUN en /gun');
    return;
  }
}).listen(PORT);

// radisk: true + file: 'data'  →  el relay cachea localmente lo que ve pasar,
// para poder retransmitirlo a quien se conecte después aunque el que lo
// publicó ya no esté online. En hosts con disco efímero (ej. Render free)
// esta caché se pierde en cada reinicio — no es grave: cada usuario sigue
// teniendo su propia copia en su celular, el relay solo deja de tener el
// "respaldo" temporal hasta que ese usuario vuelva a conectarse.
const gun = Gun({
  web: server,
  radisk: true,
  file: 'data',
});

console.log(`Relay ArtNet P2P escuchando en el puerto ${PORT}`);
console.log(`Endpoint GUN: http://localhost:${PORT}/gun`);
