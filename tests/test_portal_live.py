import json,urllib.request,urllib.error, pathlib, os
BASE='https://miyufzrrvjuaczggsmtk.supabase.co/functions/v1/wholewren-portal'
ORIGIN='https://marksheininwork-netizen.github.io'
if os.environ.get("WHOLEWREN_QA_ALLOW_LIVE")!="1": raise SystemExit("Explicit fictional QA-only live test authorization required")
secret_file=os.environ.get("WHOLEWREN_QA_ADMIN_FILE")
if not secret_file: raise SystemExit("Supply a protected temporary QA-only admin key file")
key=json.load(open(secret_file))["key"]
passes=[]
def call(path,method='GET',body=None,token=None,origin=ORIGIN):
 headers={'Origin':origin}
 if token: headers['Authorization']='Bearer '+token
 data=None
 if body is not None: headers['Content-Type']='application/json'; data=json.dumps(body).encode()
 req=urllib.request.Request(BASE+path,headers=headers,data=data,method=method)
 try:
  with urllib.request.urlopen(req,timeout=20) as resp: status=resp.status; content=resp.read(); header=resp.headers
 except urllib.error.HTTPError as resp: status=resp.code;content=resp.read();header=resp.headers
 try: result=json.loads(content) if content else {}
 except: result={}
 return status,result,header
def expect(name, code, path,method='GET',body=None,token=None,origin=ORIGIN):
 status,v,h=call(path,method,body,token,origin)
 if status!=code:raise AssertionError(f'{name}: HTTP {status}, expected {code}; error={v.get("error","other")}')
 passes.append(name);print('PASS',name,flush=True)
 return v,h
def check(name,x):
 assert x,name;passes.append(name);print('PASS',name,flush=True)
health,h=expect('HTTPS health',200,'/health');check('health true',health.get('ok') is True);check('no-store',h.get('Cache-Control')=='no-store')
expect('anonymous workspace blocked',401,'/workspace')
expect('untrusted origin blocked',403,'/health',origin='https://untrusted.invalid')
_,h=expect('native null origin preflight',204,'/workspace','OPTIONS',origin='null');check('native origin response',h.get('Access-Control-Allow-Origin')=='null')
expect('malformed access key denied',401,'/login','POST',{'accessKey':'incorrect'})
admin,_=expect('test admin sign in',200,'/login','POST',{'accessKey':key});check('admin role',admin['account']['role']=='admin')
at=admin['session']
a,_=expect('create test A',200,'/clients','POST',{'label':'Fictional QA Client A'},at)
b,_=expect('create test B',200,'/clients','POST',{'label':'Fictional QA Client B'},at)
check('distinct high entropy keys',len(a['accessKey'])==len(b['accessKey'])==64 and a['accessKey']!=b['accessKey'])
expect('create A project',200,'/projects','POST',{'client':a['id'],'title':'Fictional A project','summary':'Synthetic QA','status':'Planned'},at)
expect('create B project',200,'/projects','POST',{'client':b['id'],'title':'Fictional B project','summary':'Synthetic QA','status':'Review'},at)
workspace,_=expect('admin list projects',200,'/workspace',token=at)
pa=next(p for p in workspace['projects'] if p['account_id']==a['id'])['id'];pb=next(p for p in workspace['projects'] if p['account_id']==b['id'])['id'];check('admin sees both',pa!=pb)
expect('admin adds A milestone',200,'/milestones','POST',{'project':pa,'title':'QA milestone','status':'Complete','due':'2027-01-01'},at)
expect('admin adds B deliverable',200,'/deliverables','POST',{'project':pb,'title':'Synthetic link','detail':'QA only','url':'https://example.com/qa'},at)
expect('unsafe link rejected',400,'/deliverables','POST',{'project':pa,'title':'Unsafe','detail':'','url':'javascript:alert(1)'},at)
aa,_=expect('A login',200,'/login','POST',{'accessKey':a['accessKey']});bb,_=expect('B login',200,'/login','POST',{'accessKey':b['accessKey']})
sa,sb=aa['session'],bb['session']
wa,_=expect('A workspace',200,'/workspace',token=sa);wb,_=expect('B workspace',200,'/workspace',token=sb)
check('A scoped only own data',len(wa['projects'])==1 and wa['projects'][0]['id']==pa and len(wa['milestones'])==1 and not wa['deliverables'] and not wa['accounts'])
check('B scoped only own data',len(wb['projects'])==1 and wb['projects'][0]['id']==pb and not wb['milestones'] and len(wb['deliverables'])==1 and not wb['accounts'])
expect('client cannot create admin',403,'/clients','POST',{'label':'Not allowed'},sa)
expect('client cannot alter project',403,'/projects/status','POST',{'project':pa,'status':'Complete'},sa)
expect('client cannot post to B project',404,'/requests','POST',{'project':pb,'title':'Unauthorized','detail':'QA'},sa)
expect('client post own request',200,'/requests','POST',{'project':pa,'title':'Fictional request','detail':'QA only'},sa)
wa,_=expect('request persists',200,'/workspace',token=sa);check('request exists with correct text',wa['requests'][0]['title']=='Fictional request')
expect('delete without confirmation refused',400,'/account','DELETE',{'confirm':'no'},sa)
expect('delete A account',200,'/account','DELETE',{'confirm':'DELETE'},sa)
expect('A session rejected',401,'/workspace',token=sa)
w,_=expect('admin confirms deleted client cascade',200,'/workspace',token=at);check('A records no longer in active workspace',all(p['id']!=pa for p in w['projects']) and not any(x['project_id']==pa for x in w['requests']+w['milestones']))
rot,_=expect('rotate B key',200,'/clients/rotate','POST',{'client':b['id']},at)
expect('old B session refused',401,'/workspace',token=sb)
expect('old B key invalid',401,'/login','POST',{'accessKey':b['accessKey']})
bbnew,_=expect('new B key works',200,'/login','POST',{'accessKey':rot['accessKey']})
expect('delete B account',200,'/account','DELETE',{'confirm':'DELETE'},bbnew['session'])
expect('admin signout',200,'/logout','POST',{},at)
expect('admin session revoked',401,'/workspace',token=at)
print(json.dumps({'passed':len(passes),'checks':passes},indent=2))
print('TOTAL',len(passes))
