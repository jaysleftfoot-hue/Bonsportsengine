// The body of a jump at the basket, from the run-up to after the landing. There is no recorded dunk in the CMU collection: these are
// running leaps, jumps off both feet and jumps up to grab something. What the ball arm does on top of them is in live/live_dunk.gd.
// node jumps.mjs <dumped mocap/cmu_3> ../../live/motion.json, after moves.mjs.
// Rows: 8 over the last third of a second on the floor, 8 up to the top, 8 down to the floor, 6 after that (one every 4 frames of a 60th).
// A row: hips ahead of the feet (legs), hips and back bent, hips and back turned, back to the side (radians), then for the leg that
// goes up first and for the leg he jumps off: ahead, pulled up, out to the side (legs), toes down (radians); then where the hand on
// the side of the first leg and the other hand are: out to the side, up, ahead of the middle between the shoulders (lengths of his arm).
// Everything as if he jumped off his left foot.
import fs from 'fs';
const [,,dir,file]=process.argv;
const TAKES={one:[['49_04',79,94,108],['49_05',23,40,54],['127_21',36,50,65],['127_22',38,54,69]],two:[['75_02',31,40,47],['75_03',43,52,61]],stand:[['16_04',80,98,116],['118_05',137,154,169],['14_09',1265,1280,1293]]};
const still_of=kind=>kind==='stand'?0.35:1;
const RUN=20,r=x=>+x.toFixed(3),sub=(a,b)=>a.map((x,k)=>x-b[k]),len=a=>Math.hypot(...a),wrap=a=>Math.atan2(Math.sin(a),Math.cos(a));
const turn=(q,v)=>{const u=q.slice(0,3),c=(a,b)=>[a[1]*b[2]-a[2]*b[1],a[2]*b[0]-a[0]*b[2],a[0]*b[1]-a[1]*b[0]];const t=c(u,v).map(x=>2*x),w=c(u,t);return v.map((x,i)=>x+q[3]*t[i]+w[i])};
const euler=q=>{const f=turn(q,[0,0,1]),x=turn(q,[1,0,0]);return[Math.atan2(f[0],f[2]),Math.atan2(-f[1],Math.hypot(f[0],f[2])),Math.asin(Math.max(-1,Math.min(1,x[1])))]};
const out={};
for(const kind in TAKES)for(const [n,a,top,z] of TAKES[kind]){
 const c=JSON.parse(fs.readFileSync(`${dir}/${n}.json`)),b=Object.fromEntries(c.bones.map((x,i)=>[x,i])),leg=c.rest[0][1]-c.rest[b.lFoot][1];
 const last=c.frames.length-1;
 const p=(t,k)=>{t=Math.max(0,Math.min(last,t));const i=Math.round(t),o=[0,0,0,0,0,0,0],g=c.frames[i][b[k]];for(let d=-2;d<=2;d++){const f=c.frames[Math.max(0,Math.min(last,i+d))][b[k]],w=3-Math.abs(d),s=f[3]*g[3]+f[4]*g[4]+f[5]*g[5]+f[6]*g[6]<0?-1:1;for(let m=0;m<7;m++)o[m]+=f[m]*w*(m>2?s:1)}const l=len(o.slice(3));return o.map((x,m)=>m<3?x/9:x/l)};
 const A=p(a-10,'hip'),Z=p(top,'hip');let head=kind==='stand'?euler(p(a,'hip').slice(3))[0]:Math.atan2(Z[0]-A[0],Z[2]-A[2]);
 const see=v=>[v[0]*Math.cos(head)-v[2]*Math.sin(head),v[1],v[0]*Math.sin(head)+v[2]*Math.cos(head)]; // to his left, up, ahead
 // The foot that stays longer on the floor is the one he jumps off.
 const off=p(a,'lFoot')[1]<=p(a,'rFoot')[1]?'l':'r',first=off==='l'?'r':'l',flip=off==='l'?1:-1;
 const still=still_of(kind);
 const row=(t,on)=>{const h=p(t,'hip'),e=euler(h.slice(3)),k=euler(p(t,'chest').slice(3)),F={l:p(t,'lFoot'),r:p(t,'rFoot')};
  // From a stand he turned away while he reached. Here he stays in front of the basket.
  const o=[see([h[0]-(F.l[0]+F.r[0])/2,0,h[2]-(F.l[2]+F.r[2])/2])[2]/leg,e[1],k[1]-e[1],flip*wrap(e[0]-head)*still,flip*wrap(k[0]-e[0]),flip*k[2]*still];
  for(const s of[first,off]){const g=see(sub(F[s].slice(0,3),h.slice(0,3)));o.push(g[2]/leg,1+g[1]/leg,(s==='l'?1:-1)*g[0]/leg,euler(F[s].slice(3))[1])}
  const L=p(t,'lShldr').slice(0,3),R=p(t,'rShldr').slice(0,3),mid=L.map((x,i)=>(x+R[i])/2);let ax=[L[0]-R[0],L[2]-R[2]];const m=len(ax);ax=ax.map(x=>x/m);
  for(const s of[first,off]){const g=sub(p(t,s+'Hand').slice(0,3),mid),arm=len(sub(p(t,s+'Shldr').slice(0,3),p(t,s+'ForeArm').slice(0,3)))+len(sub(p(t,s+'ForeArm').slice(0,3),p(t,s+'Hand').slice(0,3)));o.push((s==='l'?1:-1)*(g[0]*ax[0]+g[2]*ax[1])/arm,g[1]/arm,(-g[0]*ax[1]+g[2]*ax[0])/arm)}
  return o.map(r)};
 const rows=[];for(let k=0;k<8;k++)rows.push(row(a-RUN+RUN*k/8));for(let k=0;k<8;k++)rows.push(row(a+(top-a)*k/8));for(let k=0;k<8;k++)rows.push(row(top+(z-top)*k/8));for(let k=0;k<=6;k++)rows.push(row(z+4*k));
 (out[kind]??=[]).push(rows.flat());
 if(process.env.SHOW){console.log(kind,n,'off',off,'leg',leg.toFixed(2));rows.forEach((x,i)=>console.log(String(i).padStart(3),x.map(v=>v.toFixed(2).padStart(6)).join('')))}}
const data=JSON.parse(fs.readFileSync(file));data.jumps=out;
fs.writeFileSync(file,JSON.stringify(data).replace(/("(\w+)":[\[{])/g,'\n$1'));
