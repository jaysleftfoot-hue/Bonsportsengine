// What both hands and the body do in a pass, when a caught ball comes down, in a layup and in a jump for the ball.
// node moves.mjs <dumped mocap/cmu> <dumped mocap/cmu_2> ../../live/motion.json, after final.mjs and landing.mjs
// Hands: where the left and the right wrist are, aside (to his left), up and ahead of the middle between his shoulders, in lengths
// of his arm, 30 times a second. "zero" is the row of the moment that counts: the ball leaves his hands, he leaves the floor, or he has it.
// Body: the six numbers of a shot (see LiveMotion.shot): ten rows up to that moment, then one every four frames of a 60th.
import fs from 'fs';
const [,,one,two,file]=process.argv;const read=(dir,name)=>JSON.parse(fs.readFileSync(`${dir}/${name}.json`));
const SHOTS=[['pass',two,'15_12',1040,26,44],['pass',two,'15_12',1140,26,44],['down',two,'15_12',966,0,42],['layup',one,'124_06',183,22,46],['board',two,'14_08',358,24,30]];
const r=x=>+x.toFixed(3),sub=(a,b)=>a.map((x,k)=>x-b[k]),len=a=>Math.hypot(...a);
const euler=q=>{const rot=v=>{const u=[q[0],q[1],q[2]],c=(a,b)=>[a[1]*b[2]-a[2]*b[1],a[2]*b[0]-a[0]*b[2],a[0]*b[1]-a[1]*b[0]];const t=c(u,v).map(x=>2*x),w=c(u,t);return v.map((x,i)=>x+q[3]*t[i]+w[i])};const f=rot([0,0,1]),x=rot([1,0,0]);const yaw=Math.atan2(f[0],f[2]);
 return[yaw,Math.atan2(-f[1],Math.hypot(f[0],f[2])),Math.asin(Math.max(-1,Math.min(1,x[1])))]};
const wrap=a=>Math.atan2(Math.sin(a),Math.cos(a));
const all={};
for(const [name,dir,clip,zero,before,after] of SHOTS){
 const c=read(dir,clip),b=Object.fromEntries(c.bones.map((x,i)=>[x,i])),leg=c.rest[0][1];
 // five frames, the middle one most, against the shaking of the markers
 const p=(i,k)=>{const o=[0,0,0,0,0,0,0];for(let d=-2;d<=2;d++){const f=c.frames[i+d][b[k]],g=c.frames[i][b[k]],w=3-Math.abs(d),s=f[3]*g[3]+f[4]*g[4]+f[5]*g[5]+f[6]*g[6]<0?-1:1;for(let m=0;m<7;m++)o[m]+=f[m]*w*(m>2?s:1)}const l=Math.hypot(...o.slice(3));return o.map((x,m)=>m<3?x/9:x/l)};
 const hands=[];
 for(let i=zero-before;i<=zero+after;i+=2){const L=p(i,'lShldr').slice(0,3),R=p(i,'rShldr').slice(0,3);let ax=[L[0]-R[0],L[2]-R[2]];const m=len(ax);ax=ax.map(x=>x/m);const mid=L.map((x,k)=>(x+R[k])/2);
  for(const s of['l','r']){const g=sub(p(i,s+'Hand').slice(0,3),mid),arm=len(sub(p(i,s+'Shldr').slice(0,3),p(i,s+'ForeArm').slice(0,3)))+len(sub(p(i,s+'ForeArm').slice(0,3),p(i,s+'Hand').slice(0,3)));hands.push((g[0]*ax[0]+g[2]*ax[1])/arm,g[1]/arm,(-g[0]*ax[1]+g[2]*ax[0])/arm)}}
 const head=euler(p(zero,'hip').slice(3))[0];
 const pose=i=>{const h=p(i,'hip'),ch=p(i,'chest'),e=euler(h.slice(3)),k=euler(ch.slice(3)),f=['l','r'].map(s=>p(i,s+'Foot'));const d=[(h[0]-(f[0][0]+f[1][0])/2)/leg,(h[2]-(f[0][2]+f[1][2])/2)/leg];
  return[d[0]*Math.sin(head)+d[1]*Math.cos(head),e[1],k[1]-e[1],wrap(e[0]-head),wrap(k[0]-e[0]),k[2]]};
 const body=[];for(let k=0;k<=10;k++)body.push(...pose(Math.round(zero-before*(1-k/10))));for(let k=4;k<=after;k+=4)body.push(...pose(zero+k));
 (all[name]??=[]).push({zero:before/2,hands,body})}
const data=JSON.parse(fs.readFileSync(file));data.moves={};
for(const n in all){const l=all[n],mean=k=>l[0][k].map((_,i)=>r(l.reduce((s,x)=>s+x[k][i],0)/l.length));data.moves[n]={zero:l[0].zero,hands:mean('hands')};if(n==='pass'||n==='board')data.shots[n]=mean('body');console.log(n,l.length,'takes',data.moves[n].hands.length/6,'rows')}
for(const n of['pass','board'])for(let q=0;q<6;q++)console.log(n,['z','pelP','spP','pelY','spY','roll'][q],data.shots[n].filter((_,i)=>i%6==q).map(x=>q?(x*57.3).toFixed(0):x.toFixed(2)).join(' '));
fs.writeFileSync(file,JSON.stringify(data).replace(/("(\w+)":[\[{])/g,'\n$1'));
