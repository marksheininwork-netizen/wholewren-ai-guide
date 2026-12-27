const ORIGINS=new Set(["https://marksheininwork-netizen.github.io","study-guide://local","null"]);
const TOKEN=/^[a-f0-9]{64}$/;
const ID=/^[0-9a-f-]{36}$/;
const projectStates=["Planned","In progress","Review","Complete"];
const milestoneStates=["Planned","In progress","Complete"];
const requestStates=["Open","In progress","Resolved"];
const now=()=>Math.floor(Date.now()/1000);
const token=()=>Array.from(crypto.getRandomValues(new Uint8Array(32)),x=>x.toString(16).padStart(2,"0")).join("");
const hash=async x=>Array.from(new Uint8Array(await crypto.subtle.digest("SHA-256",new TextEncoder().encode(x))),b=>b.toString(16).padStart(2,"0")).join("");
class HttpError extends Error{constructor(status,message){super(message);this.status=status}}
const problem=(s,m)=>{throw new HttpError(s,m)};
function str(x,max,min=1){if(typeof x!=="string"||x.trim().length<min||x.trim().length>max)problem(400,"Check the required fields and lengths.");return x.trim()}
function id(x){if(typeof x!=="string"||!ID.test(x))problem(400,"Invalid identifier.");return x}
function status(x,allowed){if(!allowed.includes(x))problem(400,"Invalid status.");return x}
function link(x){if(!x)return "";let u;try{u=new URL(str(x,800))}catch{problem(400,"Use a valid HTTPS deliverable link.")}if(u.protocol!=="https:"||u.username||u.password)problem(400,"Use a valid HTTPS deliverable link.");return u.href}
async function body(req){if(!req.headers.get("content-type")?.startsWith("application/json"))problem(415,"JSON required.");let total=0;const reader=req.body?.getReader();if(!reader)problem(400,"Missing request.");const chunks=[];while(true){const {value,done}=await reader.read();if(done)break;total+=value.length;if(total>12000){await reader.cancel();problem(413,"Request too large.")}chunks.push(value)}const raw=new Uint8Array(total);let i=0;for(const part of chunks){raw.set(part,i);i+=part.length}try{const j=JSON.parse(new TextDecoder().decode(raw));if(!j||typeof j!=="object"||Array.isArray(j))throw Error();return j}catch{problem(400,"Invalid JSON.")}}
const stmt=(db,sql,...v)=>db.prepare(sql).bind(...v);
const one=(db,sql,...v)=>stmt(db,sql,...v).first();
const all=async(db,sql,...v)=>(await stmt(db,sql,...v).all()).results;
const run=(db,sql,...v)=>stmt(db,sql,...v).run();
async function auth(req,db){const t=req.headers.get("authorization")?.match(/^Bearer ([a-f0-9]{64})$/)?.[1];if(!t)problem(401,"Sign in to your workspace.");const a=await one(db,"SELECT a.id,a.label,a.role FROM sessions s JOIN accounts a ON s.account_id=a.id WHERE s.hash=? AND s.expires>? AND a.access_expires>?",await hash(t),now(),now());if(!a)problem(401,"Session expired. Sign in again.");return a}
function admin(a){if(a.role!=="admin")problem(403,"Administrator access required.")}
async function checkProject(db,a,p){const row=await one(db,"SELECT id FROM projects WHERE id=? AND (?='admin' OR account_id=?)",id(p),a.role,a.id);if(!row)problem(404,"Project unavailable.");return row}
async function respond(req,env){
 const db=env.DB,u=new URL(req.url),path=u.pathname,method=req.method;
 if(path==="/health"&&method==="GET")return {ok:true};
 if(path==="/login"&&method==="POST"){
  const b=await body(req);
  if(typeof b.accessKey!=="string"||!TOKEN.test(b.accessKey))problem(401,"Invalid or expired access key.");
  const t=now(),window=Math.floor(t/600);
  // Global and per-key limits; do not trust client-supplied forwarding headers.
  // Access keys have 256 bits of entropy and buckets expire after 20 minutes.
  const limits=[[await hash("global:"+window),120],[await hash("key:"+b.accessKey+":"+window),15]];
  await run(db,"DELETE FROM login_limits WHERE expires<?",t);
  for(const [bucket,max] of limits){
    await run(db,"INSERT INTO login_limits(bucket,hits,expires) VALUES(?,1,?) ON CONFLICT(bucket) DO UPDATE SET hits=login_limits.hits+1 WHERE login_limits.hits<=?",bucket,t+1200,max);
    const count=await one(db,"SELECT hits FROM login_limits WHERE bucket=?",bucket);
    if(count.hits>max)problem(429,"Too many sign-in attempts. Try again later.");
  }
  const account=await one(db,"SELECT id,label,role FROM accounts WHERE access_hash=? AND access_expires>?",await hash(b.accessKey),t);
  if(!account)problem(401,"Invalid or expired access key.");
  const session=token();
  await run(db,"DELETE FROM sessions WHERE expires<=?",t);
  await run(db,"INSERT INTO sessions(hash,account_id,expires) VALUES(?,?,?)",await hash(session),account.id,t+3600);
  return {session,account,expires:t+3600};
 }
 const a=await auth(req,db);
 if(path==="/logout"&&method==="POST"){await run(db,"DELETE FROM sessions WHERE hash=?",await hash(req.headers.get("authorization").slice(7)));return {ok:true}}
 if(path==="/workspace"&&method==="GET"){
   const projects=await all(db,"SELECT id,account_id,title,summary,status,updated FROM projects WHERE (?='admin' OR account_id=?) ORDER BY updated DESC LIMIT 100",a.role,a.id);
   const scoped=(table,columns)=>all(db,"SELECT "+columns+" FROM "+table+" x JOIN projects p ON x.project_id=p.id WHERE (?='admin' OR p.account_id=?) LIMIT 500",a.role,a.id);
   const [milestones,deliverables,requests]=await Promise.all([scoped("milestones","x.id,x.project_id,x.title,x.status,x.due"),scoped("deliverables","x.id,x.project_id,x.title,x.detail,x.url"),scoped("requests","x.id,x.project_id,x.title,x.detail,x.status,x.created")]);
   const accounts=a.role==="admin"?await all(db,"SELECT id,label,role,access_expires AS expires FROM accounts ORDER BY label LIMIT 100"):[];
   return {account:a,projects,milestones,deliverables,requests,accounts};
 }
 if(path==="/account"&&method==="DELETE"){if(a.role==="admin")problem(403,"Owner account removal requires support.");const b=await body(req);if(b.confirm!=="DELETE")problem(400,"Confirm account deletion.");await run(db,"DELETE FROM accounts WHERE id=? AND role='client'",a.id);return {ok:true}}
 if(path==="/requests"&&method==="POST"){const b=await body(req);await checkProject(db,a,b.project);const title=str(b.title,120),detail=str(b.detail,2000);await run(db,"INSERT INTO requests VALUES(?,?,?,?,?,?)",crypto.randomUUID(),b.project,title,detail,"Open",now());return {ok:true}}
 admin(a);
 if(path==="/clients"&&method==="POST"){const b=await body(req),key=token(),i=crypto.randomUUID();await run(db,"INSERT INTO accounts VALUES(?,?,?,?,?,?)",i,str(b.label,100),"client",await hash(key),now(),now()+90*86400);return {id:i,accessKey:key}}
 if(path==="/clients/rotate"&&method==="POST"){const b=await body(req),i=id(b.client),key=token();if(!await one(db,"SELECT id FROM accounts WHERE id=? AND role='client'",i))problem(404,"Client unavailable.");await db.batch([stmt(db,"UPDATE accounts SET access_hash=?,access_expires=? WHERE id=? AND role='client'",await hash(key),now()+90*86400,i),stmt(db,"DELETE FROM sessions WHERE account_id=?",i)]);return {accessKey:key}}
 if(path==="/projects"&&method==="POST"){const b=await body(req),c=id(b.client);if(!await one(db,"SELECT id FROM accounts WHERE id=? AND role='client'",c))problem(404,"Client unavailable.");await run(db,"INSERT INTO projects VALUES(?,?,?,?,?,?)",crypto.randomUUID(),c,str(b.title,120),str(b.summary,1500,0),status(b.status,projectStates),now());return {ok:true}}
 if(path==="/projects/status"&&method==="POST"){const b=await body(req);await checkProject(db,a,b.project);await run(db,"UPDATE projects SET status=?,updated=? WHERE id=?",status(b.status,projectStates),now(),b.project);return {ok:true}}
 if(path==="/milestones"&&method==="POST"){const b=await body(req);await checkProject(db,a,b.project);let due=str(b.due||"",10,0);if(due&&!/^\d{4}-\d{2}-\d{2}$/.test(due))problem(400,"Use a valid date.");await run(db,"INSERT INTO milestones VALUES(?,?,?,?,?)",crypto.randomUUID(),b.project,str(b.title,120),status(b.status,milestoneStates),due);return {ok:true}}
 if(path==="/milestones/status"&&method==="POST"){const b=await body(req);await run(db,"UPDATE milestones SET status=? WHERE id=?",status(b.status,milestoneStates),id(b.id));return {ok:true}}
 if(path==="/deliverables"&&method==="POST"){const b=await body(req);await checkProject(db,a,b.project);await run(db,"INSERT INTO deliverables VALUES(?,?,?,?,?)",crypto.randomUUID(),b.project,str(b.title,120),str(b.detail,2000,0),link(b.url));return {ok:true}}
 if(path==="/requests/status"&&method==="POST"){const b=await body(req);await run(db,"UPDATE requests SET status=? WHERE id=?",status(b.status,requestStates),id(b.id));return {ok:true}}
 problem(404,"Not found.");
}
export default {async scheduled(event,env){const t=now();await env.DB.batch([stmt(env.DB,"DELETE FROM sessions WHERE expires<=?",t),stmt(env.DB,"DELETE FROM login_limits WHERE expires<=?",t)])},async fetch(req,env){
 const origin=req.headers.get("Origin"),headers={"Content-Type":"application/json; charset=utf-8","Cache-Control":"no-store","X-Content-Type-Options":"nosniff","Vary":"Origin","Referrer-Policy":"no-referrer"};
 if(origin&&ORIGINS.has(origin)){headers["Access-Control-Allow-Origin"]=origin;headers["Access-Control-Allow-Headers"]="authorization, content-type";headers["Access-Control-Allow-Methods"]="GET, POST, DELETE, OPTIONS";headers["Access-Control-Max-Age"]="600"}
 if(origin&&!ORIGINS.has(origin))return new Response(JSON.stringify({error:"Origin not allowed."}),{status:403,headers});
 if(req.method==="OPTIONS")return new Response(null,{status:204,headers});
 try{return new Response(JSON.stringify(await respond(req,env)),{status:200,headers})}
 catch(e){return new Response(JSON.stringify({error:e instanceof HttpError?e.message:"Service temporarily unavailable."}),{status:e instanceof HttpError?e.status:503,headers})}
}};
