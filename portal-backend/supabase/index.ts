// Dedicated private portal schema; no credentials in source or client bundle.
import postgres from "npm:postgres@3.4.7";
import worker from "./worker.mjs";
import {postgresAdapter} from "./adapter.mjs";

const url = Deno.env.get("SUPABASE_DB_URL");
if (!url) throw new Error("Database configuration unavailable");
const sql = postgres(url, { prepare: false, max: 2, idle_timeout: 10, connect_timeout: 10 });
const DB = postgresAdapter(sql);
const prefix = "/wholewren-portal";

// The Worker handles high-entropy access-key verification, short-lived bearer
// sessions and server-enforced ownership. The Supabase JWT gateway must remain
// off for this custom-auth-only endpoint; every data route checks a session.
Deno.serve(async (request: Request) => {
  const url = new URL(request.url);
  // Functions routing may include /functions/v1/<function> or just /<function>.
  const originalPath = url.pathname;
  if (originalPath.startsWith("/functions/v1" + prefix)) {
    url.pathname = originalPath.slice(("/functions/v1" + prefix).length) || "/";
  } else if (originalPath.startsWith(prefix)) {
    url.pathname = originalPath.slice(prefix.length) || "/";
  }
  // Only the Worker will handle recognized methods and paths.
  // Rate limiting uses global and per-key buckets, not arbitrary forwarding headers.
  const headers = new Headers(request.headers);
  headers.delete("cf-connecting-ip");
  return worker.fetch(new Request(url.toString(), {method:request.method, headers,
    body: request.method==="GET"||request.method==="HEAD"||request.method==="OPTIONS" ? undefined : request.body,
    redirect:"error"}), {DB});
});
