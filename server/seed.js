/**
 * Seeds the database with an admin user and a starter channel catalog.
 *
 *   node seed.js            -> adds missing seed data, keeps existing rows
 *   node seed.js --reset    -> wipes db.json first (channels + messages)
 *
 * Credentials come from the environment when present:
 *   ADMIN_EMAIL     (default admin@iradiocorporation.com)
 *   ADMIN_PASSWORD  (default iRadio@2026  - change it after first login)
 *
 * The server runs the same seeding on first boot, so this script is only
 * needed when you want to reset or re-seed by hand.
 */
const { seedDefaults } = require('./seed-data');

const result = seedDefaults({ reset: process.argv.includes('--reset') });

console.log(
  result.adminCreated
    ? `admin created: ${result.adminEmail}`
    : `admin exists:  ${result.adminEmail}`
);
console.log(`channels added: ${result.channelsAdded} (total ${result.totalChannels})`);
