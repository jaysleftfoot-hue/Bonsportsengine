import fs from 'fs';import * as M from './mlib.mjs';import {feat,smooth,L,D,mirF} from './cyc.mjs';const {P,Q}=M;
const o=JSON.parse(fs.readFileSync('lib_raw.json'));
export const loop=(l)=>Array.from({length:17},(_,j)=>{const m=f=>l.reduce((a,b)=>a+f(b.S[j]),0)/l.length;return[m(v=>v[0]),m(v=>v[1]),m(v=>v[3]+v[6]),m(v=>v[4]+v[7]),m(v=>v[5]+v[8])]});
const show=(n,c)=>{console.log(n);for(const [k,t] of ['x','y','yaw','lean','roll'].entries())console.log(' ',t.padEnd(5),c.map(v=>(k<2?v[k].toFixed(2):(v[k]*D).toFixed(0))).join(' '))};
export const calm=o.beats.raw.filter(b=>b.T>=.65&&b.lean<20),low=o.beats.raw.filter(b=>b.lean>=20&&b.T<.72);
if(process.argv[1].endsWith('curves.mjs')){show('calm '+calm.length,loop(calm));show('low '+low.length,loop(low));show('cross '+o.beats.rawx.length,loop(o.beats.rawx))}
// shots: frames of the lowest point and of leaving the floor
export const SH=[['124_03',228,236],['124_05',178,186],['06_14',120,128],['06_15',144,161]];
export function shot(n,lowAt,up,pre=30,post=48){const c=M.load(n);const F=smooth(c.frames.slice(6),1);const head=M.yawOf(Q(F[up],'hip'));const ft=f=>['l','r'].map(s=>P(f,s+'Foot'));const base=ft(F[lowAt]);const gx=(base[0][0]+base[1][0])/2,gz=(base[0][2]+base[1][2])/2;const out=[];
 const at=i=>{const f=F[Math.max(0,Math.min(F.length-1,Math.round(i)))];const v=feat(f,c.rest,head,gx,gz);const fe=ft(f);const qi=M.qinv(M.yq(head));const mid=M.qrot(qi,[(fe[0][0]+fe[1][0])/2-gx,0,(fe[0][2]+fe[1][2])/2-gz]);return[v.hip[1],v.hip[2]-mid[2]/L,v.pel[1],v.spine[1],v.pel[0],v.spine[0],v.pel[2]+v.spine[2],v.foot[0][3],v.foot[1][3],v.foot[0][1]+0,v.foot[1][1]]};
 for(let k=0;k<=10;k++){const s=k/10;out.push(at(s<.4?lowAt-pre*(1-s/.4):s<.9?lowAt+(up-lowAt)*(s-.4)/.5:up+(s-.9)*10))}for(let k=1;k<=12;k++)out.push(at(up+k*4));return out}
if(process.argv[1].endsWith('curves.mjs'))for(const s of [...SH,['124_04',240,262],['124_06',168,178]]){const v=shot(...s);console.log(s[0]);for(const [k,t] of ['hip y','hip z','pelP','spP','pelY','spY','roll','tipL','tipR'].entries())console.log(' ',t.padEnd(5),v.map(x=>k<2?x[k].toFixed(2):(x[k]*D).toFixed(0)).join(' '))}
