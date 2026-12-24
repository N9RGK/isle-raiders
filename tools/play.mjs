#!/usr/bin/env node
// Hosts Isle Raiders for everyone on the home network: the web page and the relay in one.
//   node tools/play.mjs            then open the address it prints on any computer in the house
//   node tools/play.mjs --open     also opens it here
// PORT changes the port (default 8090). Needs only Node 18 or later; nothing to install.
//
// The relay part speaks the parts of the Meetpoint protocol that the game uses (list, host, join, leave, kick,
// binary frames), so the same build works here and on games.julicher.net.
import http from 'node:http';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import zlib from 'node:zlib';
import { spawn } from 'node:child_process';
import { fileURLToPath } from 'node:url';
import { WebSocketServer } from './vendor/ws/wrapper.mjs';

const ROOT = path.join(path.dirname(fileURLToPath(import.meta.url)), '..', 'build', 'web');
let port = Number(process.env.PORT || 8090);
if (!fs.existsSync(path.join(ROOT, 'index.html'))) {
  console.error('There is no browser version yet. Run tools/build_web.sh first.');
  process.exit(1);
}

// The same security rules as games.julicher.net, so anything that breaks there breaks here first.
const CSP = "default-src 'self'; style-src 'self' 'unsafe-inline'; script-src 'self' 'unsafe-inline' 'wasm-unsafe-eval'; connect-src 'self' ws: wss:; img-src 'self' data: blob:";
const TYPES = { '.html': 'text/html; charset=utf-8', '.js': 'text/javascript; charset=utf-8', '.png': 'image/png', '.wasm': 'application/wasm' };
const zipped = new Map();

function load(file) {   // read and compress once: the first visitor downloads 10 MB, not 38
  const stamp = fs.statSync(file).mtimeMs;
  if (zipped.get(file)?.stamp !== stamp) zipped.set(file, { stamp, body: zlib.gzipSync(fs.readFileSync(file), { level: 6 }) });
  return zipped.get(file).body;
}

// The page tells us here when it froze or the picture went wrong (see Trouble in tools/shell.html).
const PROBLEMS = path.join(ROOT, '..', '..', 'problems');
function problem(req, res) {
  if (req.method !== 'POST') return res.writeHead(200, { 'Content-Type': 'text/plain', 'Cache-Control': 'no-store' }).end('ok\n');
  let text = '';
  req.setEncoding('utf8');
  req.on('data', d => { text += d; if (text.length > 400000) req.destroy(); });
  req.on('end', () => {
    try {
      const what = JSON.parse(text);
      fs.mkdirSync(PROBLEMS, { recursive: true });
      if (fs.readdirSync(PROBLEMS).length < 200) {
        fs.writeFileSync(path.join(PROBLEMS, `${new Date().toISOString().replace(/[:.]/g, '-')}.json`), JSON.stringify({ from: req.socket.remoteAddress, ...what }, null, 1));
        console.log(`A problem was saved in the problems folder: ${String(what.what).slice(0, 80).replace(/[^ -~]/g, '')}`);
      }
      res.writeHead(204).end();
    } catch { res.writeHead(400).end(); }
  });
}

// Islands the family made, one small file each in the maps folder. Everyone at home gets them all; only the browser that
// made one may change it or take it out.
const MAPS = path.join(ROOT, '..', '..', 'maps');
const words = (v, most) => String(v ?? '').replace(/[\u0000-\u001f]/g, '').slice(0, most);
function goodMap(m) {
  const size = Number(m?.size), land = size * size;
  if (!Number.isInteger(size) || size < 9 || size > 25 || !/^[0-9a-f]{12}$/.test(m.id) || typeof m.tiles !== 'string' || m.tiles.length !== land || !/^[0-9ab]+$/.test(m.tiles)) return null;
  const spot = t => Number.isInteger(t) && t >= 0 && t < land;
  return { id: m.id, title: words(m.title, 24), maker: words(m.maker, 16), size, tiles: m.tiles,
    houses: (Array.isArray(m.houses) ? m.houses : []).filter(spot).slice(0, 12), villagers: /^[a-z_]{1,16}$/.test(m.villagers) ? m.villagers : '', at: spot(m.at) ? m.at : -1,
    look: /^[a-z_]{1,16}$/.test(m.look) ? m.look : '',
    buildings: (Array.isArray(m.buildings) ? m.buildings : []).filter(b => Array.isArray(b) && b.length === 2 && spot(b[0]) && /^[a-z_]{1,24}$/.test(b[1])).slice(0, 60) };
}
const readMap = id => { try { return JSON.parse(fs.readFileSync(path.join(MAPS, id + '.json'), 'utf8')); } catch { return null; } };
function maps(req, res) {
  const answer = (code, what) => res.writeHead(code, { 'Content-Type': 'application/json', 'Cache-Control': 'no-store', 'X-Content-Type-Options': 'nosniff' }).end(JSON.stringify(what));
  if (req.method === 'GET') {
    const files = fs.existsSync(MAPS) ? fs.readdirSync(MAPS).filter(f => /^[0-9a-f]{12}\.json$/.test(f)).slice(0, 300) : [];
    return answer(200, { maps: files.map(f => goodMap(readMap(f.slice(0, 12))?.map)).filter(Boolean) });
  }
  // A page from some other site must not be able to write here.
  if (req.method !== 'POST' || (req.headers.origin && req.headers.origin !== `http://${req.headers.host}`)) return answer(403, {});
  let text = '';
  req.setEncoding('utf8');
  req.on('data', d => { text += d; if (text.length > 8000) req.destroy(); });
  req.on('end', () => {
    try {
      const ask = JSON.parse(text), map = goodMap(ask.map), owner = words(ask.owner, 40);
      if (!map || !owner) return answer(400, {});
      const file = path.join(MAPS, map.id + '.json'), old = readMap(map.id);
      if (old && old.owner !== owner) return answer(403, {});
      if (ask.gone) { if (old) fs.unlinkSync(file); return answer(200, {}); }
      fs.mkdirSync(MAPS, { recursive: true });
      if (!old && fs.readdirSync(MAPS).length >= 300) return answer(507, {});
      fs.writeFileSync(file + '.tmp', JSON.stringify({ owner, map }));
      fs.renameSync(file + '.tmp', file);
      answer(200, {});
    } catch { answer(400, {}); }
  });
}

const server = http.createServer((req, res) => {
  if (req.url.split('?')[0] === '/maps') return maps(req, res);
  if (req.url.split('?')[0] === '/problem') return problem(req, res);
  let rel;
  try { rel = decodeURIComponent(new URL(req.url, 'http://x').pathname).slice(1) || 'index.html'; } catch { rel = '?'; }
  const file = path.join(ROOT, rel);
  if (!file.startsWith(ROOT + path.sep) || !fs.existsSync(file) || !fs.statSync(file).isFile()) {
    res.writeHead(404, { 'Content-Type': 'text/plain' });
    return res.end('Not found\n');
  }
  const ext = path.extname(file);
  const body = load(file);
  const head = { 'Content-Type': TYPES[ext] || 'application/octet-stream', 'Content-Encoding': 'gzip', 'Content-Length': body.length,
    'X-Content-Type-Options': 'nosniff', 'Cache-Control': ext === '.html' ? 'no-cache' : 'max-age=86400' };
  if (ext === '.html') head['Content-Security-Policy'] = CSP;
  res.writeHead(200, head);
  res.end(req.method === 'HEAD' ? undefined : body);
});

// ---------------------------------------------------------------- relay
const rooms = new Map();   // code -> { code, name, max, app, host, next, peers: Map(id -> ws), born }
const LETTERS = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';
const wss = new WebSocketServer({ server, path: '/v1/ws', maxPayload: 2 * 1024 * 1024 + 2 });
const small = info => (info && typeof info === 'object' && !Array.isArray(info) && JSON.stringify(info).length <= 512 ? info : {});
const say = (ws, m) => ws.readyState === 1 && ws.send(JSON.stringify(m));

function leave(ws) {
  const room = ws.room;
  if (!room) return;
  ws.room = null;
  room.peers.delete(ws.id);
  if (!room.peers.size) return rooms.delete(room.code);
  if (room.host === ws.id) {
    room.host = Math.min(...room.peers.keys());
    for (const p of room.peers.values()) say(p, { t: 'owner', id: room.host, was: ws.id, why: 'left' });
  }
  for (const p of room.peers.values()) say(p, { t: 'leave', id: ws.id });
}

wss.on('connection', (ws, req) => {
  const q = new URL(req.url, 'http://x').searchParams;
  ws.app = `${q.get('app')}/${q.get('ver')}`;
  ws.alive = true;
  ws.on('pong', () => { ws.alive = true; });
  ws.on('error', () => {});
  ws.on('close', () => leave(ws));
  ws.on('message', (data, binary) => {
    if (binary) {
      if (!ws.room || data.length < 3) return;
      const to = data[0];
      data[1] = ws.id;
      for (const [id, p] of ws.room.peers) if (id !== ws.id && (to === 255 || to === id) && p.readyState === 1) p.send(data);
      return;
    }
    let m;
    try { m = JSON.parse(data.toString()); } catch { return say(ws, { t: 'error', code: 'bad-request' }); }
    if (m?.t === 'list') {
      say(ws, { t: 'rooms', rooms: [...rooms.values()].filter(r => r.app === ws.app).map(r => ({
        room: r.code, code: r.code, name: r.name, players: r.peers.size, max: r.max, info: r.info, age: Math.round((Date.now() - r.born) / 1000) })) });
    } else if (m?.t === 'host') {
      leave(ws);
      let code;
      do { code = Array.from({ length: 6 }, () => LETTERS[Math.floor(Math.random() * LETTERS.length)]).join(''); } while (rooms.has(code));
      ws.id = 0;
      ws.room = { code, name: String(m.name || 'Game').slice(0, 32), max: Math.min(32, Math.max(2, Number(m.max) || 8)), app: ws.app, info: small(m.info),
        host: 0, next: 1, peers: new Map([[0, ws]]), born: Date.now() };
      rooms.set(code, ws.room);
      ws.name = 'HOST';
      say(ws, { t: 'hosted', room: code, code, you: 0 });
      console.log(`${ws.room.name} opened, code ${code}`);
    } else if (m?.t === 'join') {
      const room = rooms.get(String(m.code || m.room || '').toUpperCase());
      if (!room || room.app !== ws.app) return say(ws, { t: 'error', code: 'no-room' });
      if (room.peers.size >= room.max || room.next > 254) return say(ws, { t: 'error', code: 'full' });
      leave(ws);
      ws.id = room.next++;
      ws.name = String(m.name || 'Friend').slice(0, 32);
      ws.room = room;
      say(ws, { t: 'welcome', you: ws.id, host: room.host, room: room.code, code: room.code,
        peers: [...room.peers].map(([id, p]) => ({ id, name: p.name })), info: room.info });
      for (const p of room.peers.values()) say(p, { t: 'join', id: ws.id, name: ws.name });
      room.peers.set(ws.id, ws);
      console.log(`${ws.name} joined ${room.name}`);
    } else if (m?.t === 'leave') {
      leave(ws);
    } else if (m?.t === 'kick') {
      const out = ws.room && ws.room.host === ws.id && Number(m.id) !== ws.id && ws.room.peers.get(Number(m.id));
      if (out) { leave(out); say(out, { t: 'closed', why: 'kicked' }); }
    } else if (m?.t === 'info') {
      if (ws.room && ws.room.host === ws.id) ws.room.info = small(m.info);
    } else if (m?.t === 'ping') {
      say(ws, { t: 'pong', ts: m.ts });
    } else {
      say(ws, { t: 'error', code: 'bad-request' });
    }
  });
});
setInterval(() => {
  for (const ws of wss.clients) {
    if (!ws.alive) { ws.terminate(); continue; }
    ws.alive = false;
    ws.ping();
  }
}, 10000);

// ---------------------------------------------------------------- start
// When an update replaces this file, start again with the new one as soon as nobody is in a game. The launcher sees code 75.
const SELF = fileURLToPath(import.meta.url), BORN = fs.statSync(SELF).mtimeMs;
if (process.env.ISLE_RESTARTS) setInterval(() => {
  let now = BORN;
  try { now = fs.statSync(SELF).mtimeMs; } catch { return; }   // being replaced this very moment
  if (now !== BORN && ![...rooms.values()].some(r => r.peers.size > 1)) {
    console.log('  Isle Raiders was updated. Starting again...');
    process.exit(75);
  }
}, 4000);
server.on('error', err => {
  if (err.code !== 'EADDRINUSE') throw err;
  port += 1;   // something else has that port
  server.listen(port, '0.0.0.0');
});
wss.on('error', () => {});
server.on('listening', () => {
  // Compress the big files now, so the first players of the evening don't wait for it (or for each other).
  const warm = names => {
    if (!names.length) return;
    try { load(path.join(ROOT, names[0])); } catch { /* being replaced this very moment */ }
    setTimeout(warm, 50, names.slice(1));
  };
  setTimeout(warm, 200, fs.readdirSync(ROOT).filter(f => !f.endsWith('.zip')));
  const home = Object.values(os.networkInterfaces()).flat().filter(a => a.family === 'IPv4' && !a.internal && !a.address.startsWith('169.254.'));
  console.log('\n  Isle Raiders is ready.\n');
  console.log(`  On this computer:   http://localhost:${port}`);
  for (const a of home) console.log(`  On the others:      http://${a.address}:${port}`);
  console.log('\n  Everyone opens that address. Your islands find each other, and one tap links them.');
  console.log('  Leave this window open while you play. Press Control-C to stop.\n');
  if (process.platform === 'darwin') spawn('caffeinate', ['-i', '-w', String(process.pid)], { stdio: 'ignore' }).on('error', () => {});
  if (process.argv.includes('--open') && process.platform === 'darwin') spawn('open', [`http://localhost:${port}`], { stdio: 'ignore' }).on('error', () => {});
});
server.listen(port, '0.0.0.0');
