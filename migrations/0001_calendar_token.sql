ALTER TABLE `volunteers` ADD `calendar_token` text;--> statement-breakpoint
CREATE UNIQUE INDEX `volunteers_calendar_token_unique` ON `volunteers` (`calendar_token`);