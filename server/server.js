const http = require('http');
const fs = require('fs');
const path = require('path');
const WebSocket = require('ws');

const PORT = process.env.PORT || 8080;
const WEB_DIR = path.join(__dirname, '..', 'web');

const MIME = {
  '.html': 'text/html; charset=utf-8',
  '.js': 'application/javascript',
  '.wasm': 'application/wasm',
  '.pck': 'application/octet-stream',
  '.png': 'image/png',
  '.svg': 'image/svg+xml',
  '.css': 'text/css',
  '.json': 'application/json',
  '.ico': 'image/x-icon'
};

const server = http.createServer((req, res) => {
  let reqPath = req.url.split('?')[0];
  if (reqPath === '/') reqPath = '/index.html';
  const filePath = path.join(WEB_DIR, reqPath);

  if (fs.existsSync(filePath) && fs.statSync(filePath).isFile()) {
    const ext = path.extname(filePath).toLowerCase();
    res.writeHead(200, { 'Content-Type': MIME[ext] || 'application/octet-stream' });
    fs.createReadStream(filePath).pipe(res);
  } else {
    res.writeHead(404);
    res.end('Not Found');
  }
});

const wss = new WebSocket.Server({ server });
const rooms = new Map();

function makeCode() {
  const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  let code = '';
  for (let i = 0; i < 6; i++) code += chars[Math.floor(Math.random() * chars.length)];
  return rooms.has(code) ? makeCode() : code;
}

function broadcastRoom(roomCode, payload, exceptWs = null) {
  const room = rooms.get(roomCode);
  if (!room) return;
  const msg = JSON.stringify(payload);
  if (room.host && room.host !== exceptWs && room.host.readyState === WebSocket.OPEN) {
    room.host.send(msg);
  }
  for (const [, client] of room.clients) {
    if (client.ws !== exceptWs && client.ws.readyState === WebSocket.OPEN) {
      client.ws.send(msg);
    }
  }
}

wss.on('connection', (ws) => {
  ws.roomCode = null;
  ws.isHost = false;
  ws.playerId = Math.floor(1000 + Math.random() * 9000);

  ws.on('message', (raw) => {
    let data;
    try { data = JSON.parse(raw); } catch { return; }

    // 1. Kurucu 6 Haneli Online Oda Açar
    if (data.type === 'CREATE_ROOM') {
      const code = makeCode();
      rooms.set(code, {
        host: ws,
        clients: new Map(),
        mode: data.mode || 'ARENA'
      });
      ws.roomCode = code;
      ws.isHost = true;
      ws.send(JSON.stringify({ type: 'ROOM_CREATED', code }));
    }

    // 2. Oyuncu (.apk / .exe / Web) 6 Haneli Kodla Katılır
    else if (data.type === 'JOIN_ROOM') {
      const code = (data.code || '').toUpperCase().trim();
      const room = rooms.get(code);
      if (!room) {
        ws.send(JSON.stringify({ type: 'ERROR', message: 'Oda bulunamadı! Kodu kontrol edin.' }));
        return;
      }
      if (room.clients.size >= 32) {
        ws.send(JSON.stringify({ type: 'ERROR', message: 'Oda dolu (32/32)!' }));
        return;
      }
      ws.roomCode = code;
      ws.isHost = false;
      const pName = (data.name || 'Oyuncu').slice(0, 18);
      room.clients.set(ws.playerId, {
        ws,
        name: pName,
        skin: Number(data.skin || 0),
        color: Number(data.color || 0),
        score: 0
      });

      ws.send(JSON.stringify({
        type: 'JOINED_OK',
        code,
        playerId: ws.playerId,
        mode: room.mode
      }));

      if (room.host && room.host.readyState === WebSocket.OPEN) {
        room.host.send(JSON.stringify({
          type: 'PLAYER_JOINED',
          player: {
            id: ws.playerId,
            name: pName,
            skin: Number(data.skin || 0),
            color: Number(data.color || 0)
          }
        }));
      }

      broadcastRoom(code, {
        type: 'PLAYER_LIST',
        players: Array.from(room.clients.entries()).map(([id, c]) => ({
          id, name: c.name, skin: c.skin, color: c.color, score: c.score
        }))
      });
    }

    // 3. Kurucudan Tüm Odaya Canlı Oyun Durumu Yayını (Lobi, Maç Başlangıcı, Kare Senkronu)
    else if (data.type === 'HOST_SYNC' && ws.isHost && ws.roomCode) {
      broadcastRoom(ws.roomCode, { type: 'STATE_UPDATE', payload: data.payload }, ws);
    }

    // 4. Oyuncudan Kurucuya Hareket / Ateş / Özelleştirme
    else if (data.type === 'CLIENT_INPUT' && !ws.isHost && ws.roomCode) {
      const room = rooms.get(ws.roomCode);
      if (room && room.host && room.host.readyState === WebSocket.OPEN) {
        room.host.send(JSON.stringify({
          type: 'PLAYER_INPUT',
          playerId: ws.playerId,
          input: data.input
        }));
      }
    }
  });

  ws.on('close', () => {
    if (!ws.roomCode) return;
    const room = rooms.get(ws.roomCode);
    if (!room) return;
    if (ws.isHost) {
      broadcastRoom(ws.roomCode, { type: 'ROOM_CLOSED' });
      rooms.delete(ws.roomCode);
    } else {
      room.clients.delete(ws.playerId);
      if (room.host && room.host.readyState === WebSocket.OPEN) {
        room.host.send(JSON.stringify({ type: 'PLAYER_LEFT', playerId: ws.playerId }));
      }
      broadcastRoom(ws.roomCode, {
        type: 'PLAYER_LIST',
        players: Array.from(room.clients.entries()).map(([id, c]) => ({
          id, name: c.name, skin: c.skin, color: c.color, score: c.score
        }))
      });
    }
  });
});

server.listen(PORT, () => {
  console.log(`GemArena 2.0 Online Sunucu aktif: http://localhost:${PORT}`);
});