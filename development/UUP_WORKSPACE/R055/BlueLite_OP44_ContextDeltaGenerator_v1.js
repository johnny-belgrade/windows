// Development-only generator, source text input/output, never invokes converter.
const fs=require('node:fs'),crypto=require('node:crypto');
const [base,target,out]=process.argv.slice(2);
const sha=b=>crypto.createHash('sha256').update(b).digest('hex').toUpperCase();
const a0=fs.readFileSync(base),b0=fs.readFileSync(target);
if(sha(a0)!=='49C7B53E6E26030E20476DC619433E3296A61AB2D555C691121FD5BB2B51DE4E'||sha(b0)!=='90C71F8B4189038D55CC98582CBD680EEE94D1F1E1E027CF1600A2D3F9947B30')throw Error('PIN');
const dec=new TextDecoder('windows-1252');
const split=b=>dec.decode(b).replace(/\r\n/g,'\n').replace(/\n$/,'').split('\n');
const a=split(a0),b=split(b0),n=a.length,m=b.length,W=m+1;
const dp=new Uint16Array((n+1)*(m+1));
for(let i=n-1;i>=0;i--)for(let j=m-1;j>=0;j--)dp[i*W+j]=a[i]===b[j]?1+dp[(i+1)*W+j+1]:Math.max(dp[(i+1)*W+j],dp[i*W+j+1]);
let i=0,j=0,raw=[],start=null;
const flush=()=>{if(start){raw.push({a0:start[0],a1:i,b0:start[1],b1:j});start=null}};
while(i<n||j<m){if(i<n&&j<m&&a[i]===b[j]){flush();i++;j++}else{if(!start)start=[i,j];if(j<m&&(i===n||dp[i*W+j+1]>=dp[(i+1)*W+j]))j++;else i++}}
flush();
// Include up to five equal neighboring lines, merge overlapping contexts.
let groups=[];
for(const h of raw){const l=Math.min(5,h.a0,h.b0),r=Math.min(5,n-h.a1,m-h.b1);
const g={a0:h.a0-l,a1:h.a1+r,b0:h.b0-l,b1:h.b1+r};
const prev=groups.at(-1);if(prev&&g.a0<=prev.a1){prev.a1=Math.max(prev.a1,g.a1);prev.b1=Math.max(prev.b1,g.b1)}else groups.push(g)}
function hits(lines,pat){let count=0;for(let k=0;k<=lines.length-pat.length;k++){if(pat.every((v,z)=>lines[k+z]===v))count++}return count}
const hunks=groups.map((h,index)=>{const before=a.slice(h.a0,h.a1),after=b.slice(h.b0,h.b1);if(!before.length||hits(a,before)!==1)throw Error('NONUNIQUE '+index);return {id:index+1,before,after}});
let rebuilt=[],cursor=0;for(const h of groups){rebuilt.push(...a.slice(cursor,h.a0),...b.slice(h.b0,h.b1));cursor=h.a1}rebuilt.push(...a.slice(cursor));if(rebuilt.join('\n')!==b.join('\n'))throw Error('REBUILD');
const record={schema:'BlueLite.OP44.ContextDelta.v1',referenceInputSHA:sha(a0),referenceOutputSHA:sha(b0),hunks};
fs.writeFileSync(out,JSON.stringify(record,null,2),{flag:'wx',encoding:'utf8'});
console.log(JSON.stringify({hunks:hunks.length,rawChanges:raw.length,sourceLines:n,targetLines:m,deltaSHA:sha(fs.readFileSync(out)),bytes:fs.statSync(out).size}));
