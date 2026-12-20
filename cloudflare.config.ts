import { bindings, defineConfig } from 'cf/config';
import pkg from './package.json' with { type: 'json' };

export default defineConfig({
	worker: {
		name: 'dwumc-stream-schedule',
		compatibilityDate: '2026-12-01',
		compatibilityFlags: ['nodejs_compat'],
		env: {
			DB: bindings.d1({
				name: 'dwumc-stream-schedule',
				// Set package.json "config.d1DatabaseId" to the ID printed by `npx cf d1 create`.
				id: pkg.config.d1DatabaseId
			}),
			// Shared speedbump passwords, not real authentication. To keep them out of git,
			// switch to bindings.secret() and supply values at deploy time (cf deploy --secrets-file).
			VOLUNTEER_PASSWORD: bindings.text('MakingDisciples'),
			ADMIN_PASSWORD: bindings.text('MakingDisciples!@')
		}
	}
});
