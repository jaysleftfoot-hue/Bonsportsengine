// How far the hips give after a jump, for every metre the feet were up: from the two best landings of shooters, 15 times a second.
// node landing.mjs <folder with the dumped recordings> ../../live/motion.json, after final.mjs
import fs from 'fs';
const FROM=[['124_05',186,48],['06_15',161,36],['124_06',178,60]],STEP=4,COUNT=10;
const all=FROM.map(([name,up,down])=>{
 const c=JSON.parse(fs.readFileSync(`${process.argv[2]}/${name}.json`)),b=c.bones,leg=c.rest[0][1];
 const y=(i,k)=>c.frames[Math.min(i,c.frames.length-1)][b.indexOf(k)][1]/leg;
 const foot=i=>Math.min(y(i,'lFoot'),y(i,'rFoot'));
 let most=0,top=up;for(let i=up;i<up+down;i++)if(foot(i)>most){most=foot(i);top=i}
 // He touches the floor in the picture where his feet are down again.
 let on=top;while(foot(on)>foot(up+down+20)+.02)on++;
 const stands=y(on+60,'hip'),rise=most-foot(up+down+20);
 return Array.from({length:COUNT},(_,j)=>j?Math.max(0,(stands-y(on+j*STEP-STEP/2,'hip'))/rise):0)});
const mean=all[0].map((_,j)=>+(all.reduce((s,v)=>s+v[j],0)/all.length).toFixed(3));mean[COUNT-1]=0;
const file=process.argv[3],data=JSON.parse(fs.readFileSync(file));data.landing=mean;
fs.writeFileSync(file,JSON.stringify(data).replace(/("(\w+)":[\[{])/g,'\n$1'));console.log(all.map(v=>v.map(x=>x.toFixed(2)).join(' ')).join('\n'),'\n',mean.join(' '));
