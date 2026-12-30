import fs from 'fs';import * as M from './mlib.mjs';import {cycles,L,D,N,mirF} from './cyc.mjs';import {loop,calm,low,SH,shot} from './curves.mjs';
const raw=JSON.parse(fs.readFileSync('lib_raw.json'));const r=(x,k=3)=>+x.toFixed(k);
const avg=l=>l[0].map((_,k)=>l.reduce((a,v)=>a+v[k],0)/l.length);
const unit=v=>{v=[...v];for(let k=0;k<v.length;k+=3){const l=Math.hypot(v[k],v[k+1],v[k+2])||1;for(let m=0;m<3;m++)v[k+m]/=l}return v};
const even=c=>Math.abs(c.rt-.5)<.09;
// the arm without the ball, over the stride of the foot on its own side: the left one in the recordings as they are
const FREE={walk:[['06_02','06_03','06_04','06_05'],c=>c.sp>1.1&&even(c)&&c.q==0],back:[['06_06','06_07'],c=>Math.abs(c.q)==180],run:[['102_06','102_07'],c=>c.sp>3.6],drive:[['102_13','102_17','102_30','102_31','102_32','102_01'],c=>c.sp>2.8&&c.q==0],step:[['06_08','06_09'],c=>c.T>.45]};
const out={about:"How bodies move, worked out from recordings of real basketball players (Carnegie Mellon Graphics Lab Motion Capture Database, mocap.cs.cmu.edu, funded by NSF EIA-0196217). Made by mocap/make_motion. Lengths are in legs, angles in radians.",samples:N,gaits:{}};
for(const [n,g] of Object.entries(raw.gaits)){const S=g.pose;const G=g.gap;
 const at=(k,x)=>{x=((x%1)+1)%1*N;const i=Math.floor(x),w=x-i;return S[i%N][k]*(1-w)+S[(i+1)%N][k]*w};
 const lag=k=>[k,k+5];const o={speed:g.speed,pace:g.pace,stand:g.stand,gap:n=='step'||n=='slide'?g.gap:.5,path:g.prog.map(x=>r(Math.max(0,Math.min(1,x))))};
 const side=n=='step'||n=='slide',s=n=='back'?-1:1;const z=at(23,0)*s+at(2,0)*s;o.land=side?.45:r(Math.max(.2,z/(g.speed/g.pace*g.stand/L)));
 o.trunk=[];for(let j=0;j<N;j++)o.trunk.push(...S[j].slice(0,9).map(x=>r(x)));
 // lift and tip of the first and of the second foot, each over its own stride
 o.feet=[];for(let j=0;j<N;j++){const q=j/N;o.feet.push(r(at(22,q)),r(at(24,q)),r(at(27,q+g.gap)),r(at(29,q+g.gap)))}
 if(n=='slide'){o.arms=S.flatMap(v=>v.slice(9,21).map(x=>r(x)))}
 else{const [l,p]=FREE[n];const cs=l.flatMap(c=>cycles(c)).filter(c=>!c.mir&&p(c));const A=[];for(let j=0;j<N;j++)A.push(unit(avg(cs.map(c=>c.S[j].slice(9,15)))));o.free=cs.length;
  o.arms=[];const mir=v=>[-v[0],v[1],v[2],-v[3],v[4],v[5]];const sh=Math.round(o.gap*N);for(let j=0;j<N;j++)o.arms.push(...A[j].map(x=>r(x)),...mir(A[((j-sh)%N+N)%N]).map(x=>r(x)))}
 out.gaits[n]=o;
 const e=k=>{const v=[];for(let j=0;j<N;j+=4)v.push(o.arms[j*12+k]);return v.map(x=>x.toFixed(2)).join(' ')};
 console.log(n,'land',o.land,'free',o.free,'| up z',e(2),'| up y',e(1),'| up x',e(0),'| fore z',e(5),'| fore y',e(4),'| fore x',e(3))}
const near=l=>{const c=loop(l);const m=avg(c);// closes the loop
 const d=c[16].map((x,k)=>x-c[0][k]);return c.slice(0,16).map((v,j)=>v.map((x,k)=>x-d[k]*(j/16-.5))).map(v=>[v[0],v[1]-m[1],v[2],v[3]-m[3],v[4]])};
out.dribble={calm:near(calm).flat().map(x=>r(x)),low:near(low).flat().map(x=>r(x))};
const ss=SH.map(s=>shot(...s));const jump=ss[0].map((_,j)=>avg(ss.map(s=>s[j])));
const pick=(v,j,V)=>{const y=k=>V[Math.max(j,4)][k]-V[9][k];return[v[1],v[2],v[3],y(4),y(5),v[6]]};
out.shots={jump:jump.map((v,j)=>pick(v,j,jump)).flat().map(x=>r(x))};const fr=shot('124_04',240,262);out.shots.free=fr.map((v,j)=>pick(v,j,fr)).flat().map(x=>r(x));
const la=shot('124_06',168,178,30);out.shots.layup=la.map((v,j)=>{const p=pick(v,j,la);p[3]=Math.min(p[3],.75);return p}).flat().map(x=>r(x));
fs.writeFileSync(process.argv[2],JSON.stringify(out).replace(/("(\w+)":[\[{])/g,'\n$1'));
for(const k of ['jump','free','layup']){const a=out.shots[k];console.log(k);for(let q=0;q<6;q++)console.log('  ',['z','pelP','spP','pelY','spY','roll'][q],a.filter((_,i)=>i%6==q).map(x=>q?(x*D).toFixed(0):x.toFixed(2)).join(' '))}
