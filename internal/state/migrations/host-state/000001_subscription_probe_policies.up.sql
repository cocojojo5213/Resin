CREATE TABLE IF NOT EXISTS subscription_probe_policies (
	subscription_id      TEXT PRIMARY KEY,
	active_probe_enabled INTEGER NOT NULL DEFAULT 1 CHECK (active_probe_enabled IN (0, 1)),
	FOREIGN KEY (subscription_id) REFERENCES subscriptions(id) ON DELETE CASCADE
);
