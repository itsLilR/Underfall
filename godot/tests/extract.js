// Pulls names, descriptions and icon drawings out of concept/drill.html so both versions share them.
const fs=require('fs'),s=fs.readFileSync('concept/drill.html','utf8');
const grab=(start,end)=>{const i=s.indexOf(start);if(i<0)throw start;const j=s.indexOf(end,i);return s.slice(i+start.length,j)};
const T1=0,T2=0,T3=0,pc10=()=>0,bay=()=>0,HS=[],fmt=()=>0,pc=()=>0,sk=()=>0,P=()=>'';
const tree=eval('({'+grab('const tree={',"};\nconst trimTree"  .replace('\n',s.includes('\r\n')?'\r\n':'\n'))+'})');
const slots=eval('['+grab('const slots=[','];')+']');
const deck=eval('['+grab('deck=[',"];")+']');
const nice=()=>0,trim=()=>0,guns=[],gear={st:{},own:[],tree:{}},front=0,have={};
const feats=eval('({'+grab('const feats={','};')+'})');
const nav={};for(const m of s.matchAll(/<button id="(tb|gb|dg|ab|au)"[^>]*><svg viewBox="0 0 40 40"[^>]*>(.*?)<\/svg>/g))nav[m[1]]=m[2];
const away=grab('While you were away</strong><p id="aw"></p><svg viewBox="0 0 120 120" aria-hidden="true">','</svg>');
const pick=o=>Object.fromEntries(Object.entries(o).map(([k,v])=>[k,{n:v.n,d:typeof v.d==='string'?v.d:'',i:v.i,x:v.x,y:v.y,c:v.c&&typeof v.c==='string'?v.c:undefined,k:v.k}]));
fs.writeFileSync('godot/data/ui.json',JSON.stringify({tree:pick(tree),slots:slots.map(z=>({n:z.n,c:z.c,s:z.s,i:z.i,it:z.it})),deck:Object.fromEntries(deck.map(d=>[d[0],d[5]])),feats:pick(feats),nav,away}));
console.log(Object.keys(tree).length,slots.length,deck.length,Object.keys(feats).length,Object.keys(nav).join());
