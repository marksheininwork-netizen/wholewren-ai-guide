-- Dedicated new Supabase project. Never expose these tables through PostgREST.
CREATE SCHEMA IF NOT EXISTS wholewren_portal;
REVOKE ALL ON SCHEMA wholewren_portal FROM PUBLIC, anon, authenticated;
CREATE TABLE IF NOT EXISTS wholewren_portal.accounts(id TEXT PRIMARY KEY, label TEXT NOT NULL, role TEXT NOT NULL CHECK(role IN ('admin','client')), access_hash TEXT UNIQUE NOT NULL, created BIGINT NOT NULL, access_expires BIGINT NOT NULL);
CREATE TABLE IF NOT EXISTS wholewren_portal.sessions(hash TEXT PRIMARY KEY, account_id TEXT NOT NULL REFERENCES wholewren_portal.accounts(id) ON DELETE CASCADE, expires BIGINT NOT NULL);
CREATE INDEX IF NOT EXISTS sessions_account ON wholewren_portal.sessions(account_id);
CREATE TABLE IF NOT EXISTS wholewren_portal.projects(id TEXT PRIMARY KEY, account_id TEXT NOT NULL REFERENCES wholewren_portal.accounts(id) ON DELETE CASCADE, title TEXT NOT NULL, summary TEXT NOT NULL, status TEXT NOT NULL CHECK(status IN ('Planned','In progress','Review','Complete')), updated BIGINT NOT NULL);
CREATE INDEX IF NOT EXISTS projects_account ON wholewren_portal.projects(account_id);
CREATE TABLE IF NOT EXISTS wholewren_portal.milestones(id TEXT PRIMARY KEY, project_id TEXT NOT NULL REFERENCES wholewren_portal.projects(id) ON DELETE CASCADE, title TEXT NOT NULL, status TEXT NOT NULL CHECK(status IN ('Planned','In progress','Complete')), due TEXT NOT NULL);
CREATE TABLE IF NOT EXISTS wholewren_portal.deliverables(id TEXT PRIMARY KEY, project_id TEXT NOT NULL REFERENCES wholewren_portal.projects(id) ON DELETE CASCADE, title TEXT NOT NULL, detail TEXT NOT NULL, url TEXT NOT NULL);
CREATE TABLE IF NOT EXISTS wholewren_portal.requests(id TEXT PRIMARY KEY, project_id TEXT NOT NULL REFERENCES wholewren_portal.projects(id) ON DELETE CASCADE, title TEXT NOT NULL, detail TEXT NOT NULL, status TEXT NOT NULL CHECK(status IN ('Open','In progress','Resolved')), created BIGINT NOT NULL);
CREATE TABLE IF NOT EXISTS wholewren_portal.login_limits(bucket TEXT PRIMARY KEY, hits BIGINT NOT NULL, expires BIGINT NOT NULL);

ALTER TABLE wholewren_portal.accounts ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE wholewren_portal.accounts FROM PUBLIC, anon, authenticated;
ALTER TABLE wholewren_portal.sessions ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE wholewren_portal.sessions FROM PUBLIC, anon, authenticated;
ALTER TABLE wholewren_portal.projects ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE wholewren_portal.projects FROM PUBLIC, anon, authenticated;
ALTER TABLE wholewren_portal.milestones ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE wholewren_portal.milestones FROM PUBLIC, anon, authenticated;
ALTER TABLE wholewren_portal.deliverables ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE wholewren_portal.deliverables FROM PUBLIC, anon, authenticated;
ALTER TABLE wholewren_portal.requests ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE wholewren_portal.requests FROM PUBLIC, anon, authenticated;
ALTER TABLE wholewren_portal.login_limits ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE wholewren_portal.login_limits FROM PUBLIC, anon, authenticated;
-- No client-facing SQL functions and no public RLS policies. Server-only database access.
CREATE INDEX IF NOT EXISTS milestones_project ON wholewren_portal.milestones(project_id);
CREATE INDEX IF NOT EXISTS deliverables_project ON wholewren_portal.deliverables(project_id);
CREATE INDEX IF NOT EXISTS requests_project ON wholewren_portal.requests(project_id);
CREATE INDEX IF NOT EXISTS sessions_expiry ON wholewren_portal.sessions(expires);
CREATE INDEX IF NOT EXISTS login_limits_expiry ON wholewren_portal.login_limits(expires);
