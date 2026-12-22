/**
 * Copies the website into server/public so hosts that deploy only the server/
 * folder still serve the full site.
 *
 *   node scripts/sync-web.js      (or: npm run sync-web)
 */
const fs = require('fs');
const path = require('path');

const root = path.join(__dirname, '..');
const src = path.join(root, 'web');
const dest = path.join(root, 'server', 'public');

if (!fs.existsSync(path.join(src, 'index.html'))) {
  console.error('[sync-web] web/index.html not found - nothing to copy.');
  process.exit(1);
}

fs.rmSync(dest, { recursive: true, force: true });
fs.cpSync(src, dest, { recursive: true });

const count = (dir) =>
  fs.readdirSync(dir, { withFileTypes: true }).reduce(
    (total, entry) =>
      total +
      (entry.isDirectory() ? count(path.join(dir, entry.name)) : 1),
    0
  );

console.log(`[sync-web] copied ${count(dest)} files from web/ to server/public/`);
