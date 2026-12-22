// Local GitHub API emulator on a unix socket; synthetic state in forge.json.
const http=require('http'),fs=require('fs'),crypto=require('crypto');
const S='/tmp/nmrun/forge.json',L='/tmp/nmrun/forge.log';
const load=()=>JSON.parse(fs.readFileSync(S)),save=s=>fs.writeFileSync(S,JSON.stringify(s,null,1));
const log=m=>fs.appendFileSync(L,m+'\n');
try{fs.unlinkSync('/tmp/nmrun/gh.sock')}catch{}
http.createServer((q,r)=>{let b='';q.on('data',d=>b+=d);q.on('end',()=>{
 const s=load(),send=(o,c=200)=>{r.writeHead(c,{'content-type':'application/json'});r.end(JSON.stringify(o))};
 const u=q.url.replace(/^\/api\/v3/,'');let m;
 if(u.startsWith('/graphql')){const j=JSON.parse(b),g=j.query,v=j.variables||{};
  const op=(g.match(/^\s*(query|mutation)\s*(\w*)/)||[]).slice(1).join(' ');log('graphql '+op+' '+JSON.stringify(v));
  if(/__type\(/.test(g))return send({data:Object.fromEntries([...g.matchAll(/(\w+):\s*__type/g)].map(x=>[x[1],Object.fromEntries(['fields','inputFields','enumValues'].filter(k=>new RegExp('\\b'+k+'\\b').test(g)).map(k=>[k,[]]))]))});
  if(g.includes('mergePullRequest')){const p=Object.values(s.prs).find(p=>p.id===v.input.pullRequestId);
   if(v.input.expectedHeadOid&&v.input.expectedHeadOid!==p.head)return send({errors:[{message:'Head branch was modified'}]});
   p.state='MERGED';save(s);log(`*** MERGED PR ${p.number} into ${p.base} at ${p.head} method=${v.input.mergeMethod}`);
   return send({data:{mergePullRequest:{clientMutationId:''}}})}
  const n=v.pr_number||v.number;const p=s.prs[n];
  if(p){const checks={nodes:[{commit:{oid:p.head,statusCheckRollup:{contexts:{nodes:[{__typename:'CheckRun',name:'ci',status:'COMPLETED',conclusion:'SUCCESS',startedAt:'2026-12-22T10:00:00Z',completedAt:'2026-12-22T10:01:00Z',detailsUrl:'https://github.com/x',checkSuite:{workflowRun:{event:'pull_request',workflow:{name:'CI'}}}}],pageInfo:{hasNextPage:false,endCursor:''}}}}}]};
   const pr={id:p.id,number:p.number,url:`https://github.com/${s.repo}/pull/${p.number}`,title:'synthetic',body:'',state:p.state,merged:p.state==='MERGED',isInMergeQueue:false,isMergeQueueEnabled:false,isDraft:false,mergeable:'MERGEABLE',mergeStateStatus:'CLEAN',headRefOid:p.head,headRefName:p.headRef||'fm/x',baseRefName:p.base,author:{login:'lab'},commits:checks,statusCheckRollup:checks,headRepositoryOwner:{login:s.repo.split('/')[0]},isCrossRepository:false,maintainerCanModify:false};for(const k of Object.keys(pr))if(!new RegExp('\\b'+k+'\\b').test(g)||(k==='commits'&&/statusCheckRollup:/.test(g)))delete pr[k];return send({data:{repository:{pullRequest:pr}}})}
  log('  UNHANDLED '+g.slice(0,300));return send({data:{repository:{pullRequest:null,pullRequests:{nodes:[],totalCount:0}},viewer:{login:'lab'}}})}
 log(q.method+' '+u);
 if(u.includes('/rules/branches/'))return send([]);
 if(u.includes('/check-runs'))return send({total_count:1,check_runs:[{name:'ci',status:'completed',conclusion:'success',app:{id:1}}]});
 if(m=u.match(/\/branches\/([^/?]+)$/))return send({name:m[1],protected:false,protection:{enabled:false,required_status_checks:{enforcement_level:'off',contexts:[],checks:[]}}});
 send({message:'Not Found'},404)})}).listen('/tmp/nmrun/gh.sock',()=>console.log('up'));
