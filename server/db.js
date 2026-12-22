/**
 * Tiny JSON file database.
 * No native modules, no external services - the whole data layer is one file
 * (data/db.json) so the project stays easy to run and easy to back up.
 */
const fs = require('fs');
const path = require('path');
const crypto = require('crypto');

const DATA_DIR = process.env.DATA_DIR || path.join(__dirname, 'data');
const DB_FILE = path.join(DATA_DIR, 'db.json');

const EMPTY = { users: [], channels: [], messages: [], settings: {}, meta: { createdAt: new Date().toISOString() } };

let cache = null;

function ensureDir() {
  if (!fs.existsSync(DATA_DIR)) fs.mkdirSync(DATA_DIR, { recursive: true });
}

function read() {
  if (cache) return cache;
  ensureDir();
  if (!fs.existsSync(DB_FILE)) {
    cache = JSON.parse(JSON.stringify(EMPTY));
    write(cache);
    return cache;
  }
  try {
    cache = JSON.parse(fs.readFileSync(DB_FILE, 'utf8'));
  } catch (err) {
    console.error('[db] db.json is not valid JSON, starting from an empty database:', err.message);
    cache = JSON.parse(JSON.stringify(EMPTY));
  }
  for (const key of Object.keys(EMPTY)) {
    if (cache[key] === undefined) cache[key] = EMPTY[key];
  }
  return cache;
}

function write(data) {
  ensureDir();
  const tmp = `${DB_FILE}.tmp`;
  fs.writeFileSync(tmp, JSON.stringify(data, null, 2));
  fs.renameSync(tmp, DB_FILE);
  cache = data;
  return data;
}

function id() {
  return crypto.randomBytes(12).toString('hex');
}

function hashPassword(password, salt = crypto.randomBytes(16).toString('hex')) {
  const hash = crypto.scryptSync(String(password), salt, 64).toString('hex');
  return `${salt}:${hash}`;
}

function verifyPassword(password, stored) {
  if (typeof stored !== 'string' || !stored.includes(':')) return false;
  const [salt, hash] = stored.split(':');
  const candidate = crypto.scryptSync(String(password), salt, 64);
  const expected = Buffer.from(hash, 'hex');
  if (expected.length !== candidate.length) return false;
  return crypto.timingSafeEqual(candidate, expected);
}

module.exports = { read, write, id, hashPassword, verifyPassword, DB_FILE };
