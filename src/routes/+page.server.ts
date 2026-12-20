import { redirect } from '@sveltejs/kit';
import type { PageServerLoad } from './$types';

/** Home: admins start at events, volunteers at their own schedule. */
export const load: PageServerLoad = ({ locals }) => {
	if (!locals.me) redirect(303, '/login');
	redirect(303, locals.role === 'admin' ? '/events' : `/volunteers/${locals.me.id}`);
};
