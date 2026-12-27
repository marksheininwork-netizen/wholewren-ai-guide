CREATE EXTENSION IF NOT EXISTS pg_cron WITH SCHEMA pg_catalog;
SELECT cron.schedule('wholewren_portal_expiry','0 3 * * *',$$ DELETE FROM wholewren_portal.sessions WHERE expires<=extract(epoch from now())::bigint; DELETE FROM wholewren_portal.login_limits WHERE expires<=extract(epoch from now())::bigint; $$);
