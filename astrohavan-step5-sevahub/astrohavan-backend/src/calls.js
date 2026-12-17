// Signaling for in-app voice calls. Audio itself goes through WebRTC (coturn),
// this server only passes connection details between the two people of a booking.
const crypto = require('node:crypto');
const { WebSocketServer } = require('ws');

const MINUTE = 60 * 1000;
const RELAYED = ['offer', 'answer', 'candidate'];

/** Short lived TURN login, matching coturn's `use-auth-secret`. */
function iceServers(turn, userId) {
  if (!turn?.host || !turn?.secret) return [];
  const username = `${Math.floor(Date.now() / 1000) + 2 * 3600}:${userId}`;
  const credential = crypto.createHmac('sha1', turn.secret).update(username).digest('base64');
  const port = turn.port || 3478;
  return [{
    urls: [`turn:${turn.host}:${port}?transport=udp`, `turn:${turn.host}:${port}?transport=tcp`],
    username,
    credential,
  }];
}

function attachCalls(server, { db, secret, turn }) {
  const wss = new WebSocketServer({ server, path: '/ws', maxPayload: 64 * 1024 });
  const rooms = new Map(); // bookingId -> Map(userId -> socket)
  const send = (ws, data) => ws.readyState === ws.OPEN && ws.send(JSON.stringify(data));
  const refuse = (ws, code) => {
    send(ws, { type: 'error', code });
    ws.close();
  };

  async function join(ws, msg) {
    const token = typeof msg.token === 'string' ? msg.token : '';
    const [[booking]] = await db.query(
      `SELECT b.id, b.starts_at, b.status, b.user_id, s.user_id AS me
       FROM sessions s JOIN bookings b ON b.id = ? AND s.user_id IN (b.user_id, b.expert_id)
       WHERE s.token_hash = ? AND s.expires_at > ?`,
      [Number(msg.bookingId) || 0, crypto.createHmac('sha256', secret).update(token).digest('hex'), new Date()]);
    if (!booking || booking.status !== 'accepted') return refuse(ws, 'call_not_allowed');
    const since = Date.now() - booking.starts_at.getTime();
    if (since < -10 * MINUTE || since > 60 * MINUTE) return refuse(ws, 'call_not_open');
    if (ws.readyState !== ws.OPEN) return;

    const room = rooms.get(booking.id) || new Map();
    rooms.set(booking.id, room);
    const old = room.get(booking.me);
    room.set(booking.me, ws);
    ws.room = booking.id;
    ws.userId = booking.me;
    old?.close();

    const servers = iceServers(turn, booking.me);
    // Relay only, so the two people never learn each other's IP address.
    send(ws, { type: 'joined', iceServers: servers, relayOnly: servers.length > 0, caller: booking.me === booking.user_id });
    if (room.size === 2) for (const peer of room.values()) send(peer, { type: 'ready' });
  }

  const others = (ws) => [...(rooms.get(ws.room)?.values() || [])].filter((p) => p !== ws);

  wss.on('connection', (ws) => {
    ws.alive = true;
    ws.on('pong', () => (ws.alive = true));
    ws.on('error', () => {});
    const timer = setTimeout(() => ws.room === undefined && ws.close(), 10000);
    let joining = false;

    ws.on('message', (raw) => {
      let msg;
      try {
        msg = JSON.parse(raw);
      } catch {
        return ws.close();
      }
      if (msg?.type === 'join' && !joining) {
        joining = true;
        join(ws, msg).catch((err) => {
          console.error(err);
          refuse(ws, 'server_error');
        });
      } else if (ws.room !== undefined && RELAYED.includes(msg?.type)) {
        for (const peer of others(ws)) send(peer, msg);
      }
    });

    ws.on('close', () => {
      clearTimeout(timer);
      const room = rooms.get(ws.room);
      if (!room || room.get(ws.userId) !== ws) return;
      room.delete(ws.userId);
      for (const peer of room.values()) send(peer, { type: 'left' });
      if (!room.size) rooms.delete(ws.room);
    });
  });

  // Drop dead connections (phone lost network).
  const heartbeat = setInterval(() => {
    for (const ws of wss.clients) {
      if (!ws.alive) ws.terminate();
      else {
        ws.alive = false;
        ws.ping();
      }
    }
  }, 20000);
  server.on('close', () => clearInterval(heartbeat));
  return wss;
}

module.exports = { attachCalls, iceServers };
