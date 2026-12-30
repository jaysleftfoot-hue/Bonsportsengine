import fs from 'fs';import * as M from './mlib.mjs';import {feat,flat,smooth,cycles,contacts,mirF,L,D,N} from './cyc.mjs';import {hands,lows} from './beats.mjs';const {P,Q}=M;
// vector: 0-2 hip(x,y,z) 3-5 pelvis 6-8 spine 9-20 arms(L up,L fore,R up,R fore) 21-25 footL(x,y,z,pitch,yaw) 26-30 footR
const W=31;const out={gaits:{},loops:{},beats:{},shots:{}};
const mean=(l,w)=>{const s=l.reduce((a,_,i)=>a+(w?w[i]:1),0);return l[0].map((_,k)=>l.reduce((a,v,i)=>a+v[k]*(w?w[i]:1),0)/s)};
const normArms=v=>{v=[...v];for(let k=9;k<21;k+=3){const l=Math.hypot(v[k],v[k+1],v[k+2])||1;for(let m=0;m<3;m++)v[k+m]/=l}return v};
const FOOT_LEN=0.16;
// the foot flat and on the floor is 0
function calib(S){for(const k of[21,26]){const ys=S.map(v=>v[k+1]);const o=[...ys].sort((a,b)=>a-b);const low=o[Math.floor(o.length*.08)];const flatP=S.filter(v=>v[k+1]<low+.012).map(v=>v[k+3]).sort((a,b)=>a-b);const p0=flatP[Math.floor(flatP.length*.5)];
 for(const v of S){v[k+3]-=p0;v[k+1]=Math.max(0,v[k+1]-low-FOOT_LEN*Math.sin(Math.max(0,Math.min(v[k+3],1.4))))}}}
function gait(name,list,pick){let cs=list.flatMap(n=>cycles(n).filter(pick));
 for(const c of cs)calib(c.S);
 const S=[];for(let j=0;j<N;j++)S.push(normArms(mean(cs.map(c=>c.S[j]))));
 const av=f=>cs.reduce((a,c)=>a+f(c),0)/cs.length;const T=av(c=>c.T),sp=av(c=>c.sp);const rts=cs.filter(c=>c.rt>0);const rt=rts.reduce((a,c)=>a+c.rt,0)/rts.length;
 const side=Math.abs(cs[0].q)==90;const back=Math.abs(cs[0].q)==180;const ax=side?21:23,sg=side?1:back?-1:1;
 // world place of the left foot along the way
 const vt=sp*T/L;const pos=S.map((v,j)=>sg*(side?v[21]+v[0]:v[23]+v[2])+vt*j/N);const at=x=>{x*=N;const i=Math.floor(x);const g=k=>pos[k%N]+(k>=N?vt:0);return g(i)*(1-x+i)+g(i+1)*(x-i)};
 // on the floor: the span over which it hardly moves
 const v=j=>(at((j+1)/N)-at(j/N))*N;let off=N-1;for(let j=6;j<N-2;j++)if(v(j)>vt*0.75){off=j;break}
 const stand=off/N;const a=at(stand),b=vt+pos[0];const prog=[];for(let k=0;k<=12;k++)prog.push(+((at(stand+(1-stand)*k/12)-a)/(b-a)).toFixed(3));
 const mx=[21,26].map(k=>S.reduce((s,v)=>s+v[k],0)/N),mz=[23,28].map(k=>S.reduce((s,v)=>s+v[k],0)/N);
 out.gaits[name]={speed:+sp.toFixed(2),pace:+(1/T).toFixed(3),stand:+stand.toFixed(3),gap:+rt.toFixed(3),prog,feet:[...mx,...mz].map(x=>+x.toFixed(3)),pose:S.map(v=>v.map(x=>+x.toFixed(4)))};
 const m=k=>S.reduce((s,v)=>s+v[k],0)/N;console.log(name,cs.length,'v',sp.toFixed(2),'pace',(1/T).toFixed(2),'stand',stand.toFixed(2),'rt',rt.toFixed(2),'hip',m(1).toFixed(3),'pel',(m(4)*D).toFixed(0),'spine',(m(7)*D).toFixed(0),'feet',out.gaits[name].feet.join(' '),'lift',Math.max(...S.map(v=>v[22])).toFixed(2),'tip',(Math.max(...S.map(v=>v[24]))*D).toFixed(0),'prog',prog.join(' '),'bob',(Math.max(...S.map(v=>v[1]))-Math.min(...S.map(v=>v[1]))).toFixed(3),'pyaw',(Math.max(...S.map(v=>v[3]))*D).toFixed(0),'syaw',(Math.max(...S.map(v=>v[6]))*D).toFixed(0))}
const even=c=>Math.abs(c.rt-.5)<.07;
gait('walk',['06_02','06_03','06_04','06_05'],c=>c.sp>1.1&&even(c)&&c.q==0);
gait('back',['06_06','06_07'],c=>Math.abs(c.q)==180&&even(c));
gait('drive',['102_13','102_16','102_17','102_30','102_31','102_32','102_01'],c=>c.sp>2.8&&even(c)&&c.q==0);
gait('run',['102_06','102_07','102_08'],c=>c.sp>3.9&&even(c));
gait('step',['06_08','06_09'],c=>c.way>60&&c.rt>.5&&c.rt<.82&&c.T>.55);
gait('slide',['102_26','102_27','102_28'],c=>c.way>60&&c.way<110&&c.rt>.68&&c.sp>1.6&&c.T<.62);
// dribbling on the spot: from one push at the floor to the next, the ball in the right hand
const NB=16;
function seg(F,rest,a,b,head){const g=F.slice(a,b+1);const mx=(P(g[0],'hip')[0]+P(g.at(-1),'hip')[0])/2,mz=(P(g[0],'hip')[2]+P(g.at(-1),'hip')[2])/2;const S=[];for(let j=0;j<=NB;j++){const t=a+(b-a)*j/NB,i=Math.round(t);S.push(flat(feat(F[i],rest,head,mx,mz)))}return S}
function face(F,a,b){let s=0,c=0;for(let i=a;i<=b;i++){const y=M.yawOf(Q(F[i],'chest'));s+=Math.sin(y);c+=Math.cos(y)}return Math.atan2(s,c)}
const floorP={};
for(const [n,from,to] of [['06_13',0,2440],['06_10',40,530],['06_12',150,560],['86_14',990,1390],['86_14',2090,2460]]){const c=M.load(n);const F0=smooth(c.frames.slice(6));
 for(const mir of[false,true]){const F=mir?F0.map(mirF):F0;
 const H=F.map(f=>{const qi=M.qinv(M.yq(M.yawOf(Q(f,'chest'))));return['l','r'].map(s=>{const l=M.qrot(qi,M.sub(P(f,s+'Hand'),P(f,'hip')));return[l[0]/L,P(f,s+'Hand')[1]/L,l[2]/L]})});
 const R=lows(H,1),Lf=lows(H,0);
 for(let k=0;k+1<R.length;k++){const [a,ha,ua,,xa]=R[k],[b,hb,ub,,xb]=R[k+1];if(a<from||b>to||b-a<26||b-a>64)continue;
  const mid=Lf.filter(l=>l[0]>a+8&&l[0]<b-8&&l[2]>.24&&l[1]<.98);
  // a plain dribble: the hand goes down beside him both times
  if(!(xa<-.24&&xb<-.24&&ua>.2&&ub>.2)||mid.length)continue;
  const head=face(F,a,b);const y=M.yawOf(Q(F[a],'chest')),z=M.yawOf(Q(F[b],'chest'));if(Math.abs(M.wrap(y-z))>.6)continue;
  const S=seg(F,c.rest,a,b,head);(out.beats.raw??=[]).push({n,mir,a,T:(b-a)/60,S});}
 // over to the other hand: down on the right, then down on the left
 for(const r of R){const l=Lf.find(l=>l[0]>r[0]+14&&l[0]<r[0]+50&&l[2]>.18&&l[4]>.08);if(!l||r[2]<.25||r[4]<-.40||r[0]<from||l[0]>to||n!='06_13')continue;if(R.some(q=>q[0]>r[0]+6&&q[0]<l[0]-6))continue;
  const S=seg(F,c.rest,r[0],l[0],face(F,r[0],l[0]));(out.beats.rawx??=[]).push({n,mir,a:r[0],T:(l[0]-r[0])/60,S});}
 }}
for(const k of['raw','rawx'])for(const b of out.beats[k]){calib(b.S);const m=q=>b.S.reduce((s,v)=>s+v[q],0)/b.S.length;b.low=-m(1);b.lean=(m(4)+m(7))*D;console.log(k,b.n,b.mir?'M':' ',b.a,b.T.toFixed(2),'hip',m(1).toFixed(3),'lean',b.lean.toFixed(0),'feetx',m(21).toFixed(2),m(26).toFixed(2),'z',m(23).toFixed(2),m(28).toFixed(2))}
fs.writeFileSync('lib_raw.json',JSON.stringify(out));
