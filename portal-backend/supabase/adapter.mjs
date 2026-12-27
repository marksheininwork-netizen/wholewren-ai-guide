// Small compatibility adapter: statement text comes only from fixed server source,
// never request fields. User input is bound separately as Postgres parameters.
const TABLES="accounts|sessions|projects|milestones|deliverables|requests|login_limits";
export function translate(query){
  let pos=0;
  return query.replace(new RegExp("\\b(FROM|JOIN|INTO|UPDATE)\\s+("+TABLES+")\\b","gi"),(_,verb,table)=>verb+" wholewren_portal."+table)
    .replace(/\?/g,()=>"$"+(++pos));
}
function normalize(row){if(!row)return null;return Object.fromEntries(Object.entries(row).map(([k,v])=>[k,typeof v==="bigint"?Number(v):v]));}
export function postgresAdapter(sql){
  const prepared=(query,params=[])=>{
    const translated=translate(query);
    const exec=async(client=sql)=>await client.unsafe(translated,params);
    return { bind:(...args)=>prepared(query,args),first:async()=>normalize((await exec())[0]),all:async()=>({results:(await exec()).map(normalize)}),
      run:async()=>{ const rows=await exec(); return {meta:{changes:rows.count}}; }, execute:exec };
  };
  return {prepare:prepared,batch:async(stmts)=>sql.begin(async tx=>{const results=[];for(const s of stmts){const r=await s.execute(tx);results.push({meta:{changes:r.count}});}return results;})};
}
