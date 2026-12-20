CREATE TABLE `sessions` (
	`id_hash` text PRIMARY KEY NOT NULL,
	`volunteer_id` integer NOT NULL,
	`expires_at` text NOT NULL,
	FOREIGN KEY (`volunteer_id`) REFERENCES `volunteers`(`id`) ON UPDATE no action ON DELETE cascade
);
--> statement-breakpoint
CREATE INDEX `sessions_volunteer_id_idx` ON `sessions` (`volunteer_id`);--> statement-breakpoint
ALTER TABLE `volunteers` ADD `password_hash` text;--> statement-breakpoint
ALTER TABLE `volunteers` ADD `is_admin` integer DEFAULT false NOT NULL;--> statement-breakpoint
ALTER TABLE `volunteers` ADD `password_token_hash` text;--> statement-breakpoint
ALTER TABLE `volunteers` ADD `password_token_expires_at` text;--> statement-breakpoint
-- Emails are the login identity: normalize existing rows before enforcing uniqueness.
UPDATE `volunteers` SET `email` = NULLIF(lower(trim(`email`)), '');--> statement-breakpoint
CREATE UNIQUE INDEX `volunteers_email_unique` ON `volunteers` (`email`);--> statement-breakpoint
CREATE UNIQUE INDEX `volunteers_password_token_hash_unique` ON `volunteers` (`password_token_hash`);