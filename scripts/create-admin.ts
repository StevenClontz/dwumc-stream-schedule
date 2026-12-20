// Create (or promote) an admin and print a one-time link to set their password.
//
//   npm run admin:create -- you@example.org [--name "Your Name"]                  # local D1
//   npm run admin:create -- you@example.org --remote --origin https://your.site   # deployed D1
//
// Also a recovery tool: run it again for an existing email to restore admin access
// and get a fresh set-password link. No password goes through the shell.
import { createHash, randomBytes } from 'node:crypto';
import { spawnSync } from 'node:child_process';
import { parseArgs } from 'node:util';
import pkg from '../package.json' with { type: 'json' };

const LINK_DAYS = 7;

const { values, positionals } = parseArgs({
	allowPositionals: true,
	options: {
		remote: { type: 'boolean', default: false },
		origin: { type: 'string' },
		name: { type: 'string' }
	}
});

const email = positionals[0]?.trim().toLowerCase();
if (!email || !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email)) {
	console.error('Usage: npm run admin:create -- <email> [--name "Name"] [--remote --origin <url>]');
	process.exit(1);
}
if (values.remote && !values.origin) {
	console.error(
		'With --remote, pass --origin with the deployed site URL, e.g. https://example.org'
	);
	process.exit(1);
}
const origin = (values.origin ?? 'http://localhost:5173').replace(/\/+$/, '');
const name = values.name?.trim() || email.split('@')[0];

const token = randomBytes(32).toString('base64url');
const tokenHash = createHash('sha256').update(token).digest('hex');
const expiresAt = new Date(Date.now() + LINK_DAYS * 24 * 60 * 60 * 1000).toISOString();

// The existing name is kept when the email already belongs to a volunteer.
const sql = `INSERT INTO volunteers (name, email, is_admin, password_token_hash, password_token_expires_at)
VALUES (?, ?, 1, ?, ?)
ON CONFLICT(email) DO UPDATE SET
  is_admin = 1,
  password_token_hash = excluded.password_token_hash,
  password_token_expires_at = excluded.password_token_expires_at`;

const args = ['cf', 'd1', 'raw', pkg.config.d1DatabaseId, '--quiet', '--sql', sql];
for (const p of [name, email, tokenHash, expiresAt]) args.push('--params', p);
if (!values.remote) args.push('--local');

const result = spawnSync('npx', args, { stdio: ['ignore', 'ignore', 'inherit'] });
if (result.status !== 0) {
	console.error(`\ncf d1 raw failed (exit ${result.status}). Have the migrations been applied?`);
	process.exit(result.status ?? 1);
}

console.log(`\n${email} is an admin in the ${values.remote ? 'remote' : 'local'} database.`);
console.log(`Open this link within ${LINK_DAYS} days to set the password (it works once):\n`);
console.log(`  ${origin}/set-password/${token}\n`);
