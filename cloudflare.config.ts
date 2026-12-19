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
			// Not a secret: a shared speedbump password, not real authentication.
			APP_PASSWORD: bindings.text('MakingDisciples')
		}
	}
});
