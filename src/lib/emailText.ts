/** Copy-paste-ready email for an invite or password-reset link. */
export type PasswordLinkKind = 'invite' | 'reset';

export function passwordEmail(opts: {
	kind: PasswordLinkKind;
	name: string;
	email: string;
	link: string;
	expiresAt: string;
}): { subject: string; body: string } {
	const firstName = opts.name.trim().split(/\s+/)[0] || opts.name;
	const origin = new URL(opts.link).origin;
	const expires = new Date(opts.expiresAt).toLocaleDateString(undefined, {
		weekday: 'long',
		month: 'long',
		day: 'numeric'
	});

	if (opts.kind === 'invite') {
		return {
			subject: "You're invited to the DWUMC livestream schedule",
			body: `Hi ${firstName},

You've been added as a livestream volunteer. Use this link to set your password:

${opts.link}

The link works once and expires on ${expires}. After that, sign in at ${origin}/login with this email address (${opts.email}) to mark when you're available and see your assignments.

Thanks for serving!`
		};
	}

	return {
		subject: 'Reset your livestream schedule password',
		body: `Hi ${firstName},

Here's a link to choose a new password:

${opts.link}

The link works once and expires on ${expires}. After that, sign in at ${origin}/login with this email address (${opts.email}).

If you didn't ask for this, you can ignore this email. Your current password stops working once you set a new one.`
	};
}
