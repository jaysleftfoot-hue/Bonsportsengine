// node tests/tackle_verdict.mjs part.txt ... : shares over all tackles against their limits, and the faults that may never happen.
import fs from 'fs';
const all=[],errors={};let none=0;for(const f of process.argv.slice(2))for(const l of fs.readFileSync(f,'utf8').split('\n')){if(l.startsWith('TACKLE '))all.push(JSON.parse(l.slice(7)));if(l.startsWith('NOFALL'))none++;if(/SCRIPT ERROR|Parse Error/.test(l))errors[l]=(errors[l]||0)+1}
const T=all.filter(o=>o.by!=='nobody');let bad=0;
// A script error ends the function it happens in and the run goes on: nothing measured after it counts.
for(const l in errors){bad++;console.log('ERROR',errors[l]+'x',l.slice(0,200))}
const names=l=>l.map(o=>o.play.replace('run ','r').replace('pass ','p')).join(' ');
const never=(n,l)=>{if(l.length)bad++;console.log((l.length?'FAIL ':'ok   ')+n.padEnd(58),l.length,names(l).slice(0,110))};
const share=(n,f,lim,most)=>{const l=T.filter(f),p=100*l.length/Math.max(T.length,1),ok=most?p<=lim:p>=lim;if(!ok)bad++;console.log((ok?'ok   ':'FAIL ')+n.padEnd(58),p.toFixed(0)+'% ('+(most?'at most ':'at least ')+lim+'%)',most&&!ok?names(l).slice(0,90):'')};
console.log('falls',all.length,'with a tackler',T.length,'plays that ended otherwise',none);
never('goes down untouched, over nobody',all.filter(o=>o.by==='nobody'&&!o.trips));
// Why, for whoever looks into it. A brush before the fall or a man of his own excuses nothing.
for(const o of all.filter(o=>o.by==='nobody'&&!o.trips))console.log('       '+o.play+': '+(o.clipped?'touched by a defender up to 0.75 s before':'no defender near')+', own men pushed '+Math.round(o.own||0));
never('a hand pulls more than 1.1 times what it can',T.filter(o=>o.force>1.1));
never('a hand pulls from more than 8 cm away',T.filter(o=>o.reach>0.085));
never('ruled stuck while he still runs',T.filter(o=>o.ran>1.05));
never('one hand alone, no leg held, no body hit of 150',T.filter(o=>o.hands<2&&!o.tied&&o.all<150));
share('a shoulder or chest on him 0.1 s and a hit of 200',o=>o.near>=0.1&&o.body>=200,60);
share('two arms 120 degrees round him for 0.2 s',o=>o.round>=0.2,60);
share('tackler in the air at the touch',o=>o.air,15,true);
share('runner past 100 degrees when he lands',o=>o.tilt>=100,5,true);
share('tackler within 0.8 m when he lands',o=>o.far<=0.8,80);
const t=T.map(o=>o.time).sort((a,b)=>a-b),m=t[t.length>>1],ok=m>=0.5&&m<=0.8;if(!ok)bad++;
console.log((ok?'ok   ':'FAIL ')+'touch to the ground, median'.padEnd(58),m,'s (0.5 to 0.8), 90%',t[Math.floor(t.length*.9)],'slowest',t[t.length-1]);
console.log(bad?'TACKLES: '+bad+' limits broken':'TACKLES: ALL GOOD');
