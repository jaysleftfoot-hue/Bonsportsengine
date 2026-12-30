import * as M from './mlib.mjs';const {P,Q}=M;export const D=180/Math.PI,N=32;
const c0=M.load('06_02');const L=M.len(M.sub(c0.rest[14],c0.rest[13]))+M.len(M.sub(c0.rest[15],c0.rest[14]));export {L};
export const euler=q=>{// yaw*pitch*roll (Y X Z)
 const f=M.qrot(q,[0,0,1]);const yaw=Math.atan2(f[0],f[2]);const q1=M.qmul(M.qinv(M.yq(yaw)),q);const f1=M.qrot(q1,[0,0,1]);const pitch=Math.atan2(-f1[1],f1[2]);const q2=M.qmul([-Math.sin(pitch/2),0,0,Math.cos(pitch/2)],q1);const u=M.qrot(q2,[1,0,0]);return[yaw,pitch,Math.atan2(u[1],u[0])]};
export const mirF=f=>{const g=f.map(b=>[-b[0],b[1],b[2],b[3],-b[4],-b[5],b[6]]);const sw=(a,b)=>{const t=g[M.I[a]];g[M.I[a]]=g[M.I[b]];g[M.I[b]]=t};for(const n of['Collar','Shldr','ForeArm','Hand','Thigh','Shin','Foot'])sw('r'+n,'l'+n);return g};
export const smooth=(F,w=2)=>F.map((f,i)=>f.map((b,j)=>{const a=[0,0,0,0,0,0,0];let n=0;for(let k=-w;k<=w;k++){const g=F[Math.max(0,Math.min(F.length-1,i+k))][j];const s=(g[3]*b[3]+g[4]*b[4]+g[5]*b[5]+g[6]*b[6])<0?-1:1;const t=w+1-Math.abs(k);n+=t;for(let m=0;m<3;m++)a[m]+=g[m]*t;for(let m=3;m<7;m++)a[m]+=g[m]*t*s;}const l=Math.hypot(a[3],a[4],a[5],a[6]);return a.map((x,m)=>m<3?x/n:x/l)}));
export function feat(f,rest,head,gx,gz){ // ground reference
 const qi=M.qinv(M.yq(head));const hip=P(f,'hip');const o={};
 const loc=p=>M.qrot(qi,[p[0]-gx,p[1],p[2]-gz]);const h=loc(hip);
 o.hip=[h[0]/L,(hip[1]-rest[0][1])/L,h[2]/L];
 const qp=M.qmul(qi,Q(f,'hip'));o.pel=euler(qp);const qc=Q(f,'chest');o.spine=euler(M.qmul(M.qinv(Q(f,'hip')),qc));o.chest=euler(M.qmul(qi,qc));
 const ci=M.qinv(qc);o.arm=['l','r'].map(s=>[M.qrot(ci,M.norm(M.sub(P(f,s+'ForeArm'),P(f,s+'Shldr')))),M.qrot(ci,M.norm(M.sub(P(f,s+'Hand'),P(f,s+'ForeArm'))))]);
 o.foot=['l','r'].map(s=>{const p=loc(P(f,s+'Foot'));const i=M.I[s+'Foot'];const e=euler(M.qmul(qi,Q(f,s+'Foot')));return[(p[0]-h[0])/L,(p[1]-rest[i][1])/L,(p[2]-h[2])/L,e[1],e[0]]});
 return o;}
export const flat=o=>[...o.hip,...o.pel,...o.spine,...o.arm.flat(2),...o.foot.flat()];
export function contacts(F,s){const b=M.I[s+'Foot'];const v=F.map((f,i)=>{const a=F[Math.max(0,i-2)][b],c=F[Math.min(F.length-1,i+2)][b];return Math.hypot(c[0]-a[0],c[2]-a[2])*15});
 const h=F.map(f=>f[b][1]);const hs=[...h].sort((x,y)=>x-y);const low=hs[Math.floor(hs.length*.1)];
 return F.map((_,i)=>h[i]<low+0.09&&v[i]<1.1);}
export function cycles(n,dir='f'){const c=M.load(n);const all=[];
 for(const mir of[false,true]){let F=smooth(c.frames.slice(6));if(mir)F=F.map(mirF);const rest=c.rest;const on=contacts(F,'l'),onR=contacts(F,'r');
  const td=[];for(let i=2;i<F.length;i++)if(on[i]&&!on[i-1]&&!on[i-2]&&(!td.length||i-td.at(-1)>16))td.push(i);
  for(let k=0;k+1<td.length;k++){const a=td[k],b=td[k+1];const T=(b-a)/60;if(T>1.6||T<.3)continue;const ha=P(F[a],'hip'),hb=P(F[b],'hip');const vx=(hb[0]-ha[0])/T,vz=(hb[2]-ha[2])/T,sp=Math.hypot(vx,vz);const tr=Math.atan2(vx,vz);
   let my=0,mc=0;for(let i=a;i<b;i++){const y=M.yawOf(Q(F[i],'chest'));my+=Math.sin(y);mc+=Math.cos(y);}const face=Math.atan2(my,mc);const way=M.wrap(tr-face);
   // heading: travel for forward, else travel minus the nearest right angle
   const quarter=Math.round(way/(Math.PI/2))*(Math.PI/2);const head=tr-quarter;
   const S=[];for(let j=0;j<N;j++){const t=a+(b-a)*j/N,i=Math.floor(t),w=t-i;const A=F[i],B=F[Math.min(i+1,F.length-1)];const f=A.map((x,m)=>{const y=B[m];const s=(x[3]*y[3]+x[4]*y[4]+x[5]*y[5]+x[6]*y[6])<0?-1:1;const r=x.map((v,q)=>v*(1-w)+y[q]*(q>2?s:1)*w);const l=Math.hypot(r[3],r[4],r[5],r[6]);for(let q=3;q<7;q++)r[q]/=l;return r});
    const u=(t-a)/60;S.push(flat(feat(f,rest,head,ha[0]+vx*u,ha[2]+vz*u)));}
   let st=0,sr=0;for(let i=a;i<b;i++){st+=on[i];sr+=onR[i];}
   let rt=-1;for(let i=a;i<b;i++)if(onR[i]&&!onR[i-1]){rt=(i-a)/(b-a);break;}
   all.push({n,mir,a,T,sp,way:way*D,q:Math.round(quarter*D),stand:st/(b-a),standR:sr/(b-a),rt,S});}}
 return all;}
if(process.argv[1].endsWith('cyc.mjs'))for(const n of process.argv.slice(2))for(const c of cycles(n)){const m=k=>c.S.reduce((a,s)=>a+s[k],0)/N;console.log(n,c.mir?'M':' ',c.a,'T',c.T.toFixed(2),'v',c.sp.toFixed(2),'way',c.way.toFixed(0),'st',c.stand.toFixed(2),c.standR.toFixed(2),'rt',c.rt.toFixed(2),'hip',m(1).toFixed(3),'pelP',(m(4)*D).toFixed(0),'spP',(m(7)*D).toFixed(0),'yawP',(m(3)*D).toFixed(0));}
