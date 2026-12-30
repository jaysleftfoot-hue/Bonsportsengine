// Makes a font narrower or wider: outlines, advances and offsets are scaled across; kerning and hints are left out,
// and it gets a new name, as the Open Font License asks where a name is reserved.
// node narrow_font.js in.ttf out.ttf 0.85 "New Name"
const fs=require('fs');const [,,inp,out,ks,name]=process.argv,k=+ks,b=fs.readFileSync(inp);
const n=b.readUInt16BE(4),T={};for(let i=0;i<n;i++){const o=12+i*16;T[b.toString('latin1',o,o+4)]=b.subarray(b.readUInt32BE(o+8),b.readUInt32BE(o+8)+b.readUInt32BE(o+12))}
if(!T.glyf)throw 'no glyf';for(const t of ['gvar','HVAR'])if(T[t])throw 'variable';
const long=T.head.readInt16BE(50),ng=T.maxp.readUInt16BE(4),nh=T.hhea.readUInt16BE(34),r=x=>Math.round(x*k);
const loca=i=>long?T.loca.readUInt32BE(i*4):T.loca.readUInt16BE(i*2)*2;
const hm=Buffer.from(T.hmtx);for(let i=0;i<nh;i++){hm.writeUInt16BE(r(hm.readUInt16BE(i*4)),i*4);hm.writeInt16BE(r(hm.readInt16BE(i*4+2)),i*4+2)}
for(let i=nh*4;i+1<hm.length;i+=2)hm.writeInt16BE(r(hm.readInt16BE(i)),i);
// The figures all get the room of the widest, each in the middle of it, so that columns of numbers line up.
const glyphOf=c=>{for(let i=0;i<T.cmap.readUInt16BE(2);i++){const o=T.cmap.readUInt32BE(8+i*8);if(T.cmap.readUInt16BE(o)!=4)continue;const sc=T.cmap.readUInt16BE(o+6)/2;
 for(let s=0;s<sc;s++){if(c>T.cmap.readUInt16BE(o+14+s*2))continue;const st=o+16+sc*2+s*2,a=T.cmap.readUInt16BE(st);if(c<a)return 0;const d=T.cmap.readUInt16BE(st+sc*2),ro=st+sc*4,q=T.cmap.readUInt16BE(ro);
  if(!q)return (c+d)&0xffff;const g=T.cmap.readUInt16BE(ro+q+(c-a)*2);return g?(g+d)&0xffff:0}}return 0};
const digits=[...'0123456789'].map(c=>glyphOf(c.charCodeAt(0))),room=Math.max(...digits.map(g=>hm.readUInt16BE(g*4))),shift={};
for(const g of digits){if(!g||g>=nh)throw 'no figures';shift[g]=Math.round((room-hm.readUInt16BE(g*4))/2);hm.writeUInt16BE(room,g*4);hm.writeInt16BE(hm.readInt16BE(g*4+2)+shift[g],g*4+2)}
const glyphs=[];
for(let g=0;g<ng;g++){const s=loca(g),e=loca(g+1);if(e<=s){glyphs.push(Buffer.alloc(0));continue}
 const d=T.glyf.subarray(s,e),nc=d.readInt16BE(0);
 if(nc<0){if(shift[g])throw 'a figure made of parts';const h=Buffer.from(d.subarray(0,10));h.writeInt16BE(r(h.readInt16BE(2)),2);h.writeInt16BE(r(h.readInt16BE(6)),6);let p=10,parts=[h],f;
  do{f=d.readUInt16BE(p);const gi=d.readUInt16BE(p+2);p+=4;let x,y;if(f&1){x=d.readInt16BE(p);y=d.readInt16BE(p+2);p+=4}else{x=d.readInt8(p);y=d.readInt8(p+1);p+=2}
   let sz=f&8?2:f&0x40?4:f&0x80?8:0;const tr=d.subarray(p,p+sz);p+=sz;if(!(f&2))throw 'point match';
   const q=Buffer.alloc(8);q.writeUInt16BE((f|1)&~0x100,0);q.writeUInt16BE(gi,2);q.writeInt16BE(r(x),4);q.writeInt16BE(y,6);parts.push(q,tr)}while(f&0x20);
  glyphs.push(Buffer.concat(parts));continue}
 let p=10;const ends=[];for(let i=0;i<nc;i++,p+=2)ends.push(d.readUInt16BE(p));const np=nc?ends[nc-1]+1:0;p+=2+d.readUInt16BE(p);
 const F=[];while(F.length<np){const f=d[p++];F.push(f);if(f&8){let c=d[p++];while(c--)F.push(f)}}
 const X=[],Y=[];let v=0;for(const f of F){if(f&2){const a=d[p++];v+=f&16?a:-a}else if(!(f&16)){v+=d.readInt16BE(p);p+=2}X.push(v)}
 v=0;for(const f of F){if(f&4){const a=d[p++];v+=f&32?a:-a}else if(!(f&32)){v+=d.readInt16BE(p);p+=2}Y.push(v)}
 const NX=X.map(x=>r(x)+(shift[g]||0)),o=Buffer.alloc(10+nc*2+2+np*5);let w=0;o.writeInt16BE(nc,0);
 const mm=a=>a.length?[Math.min(...a),Math.max(...a)]:[0,0],[x0,x1]=mm(NX),[y0,y1]=mm(Y);o.writeInt16BE(x0,2);o.writeInt16BE(y0,4);o.writeInt16BE(x1,6);o.writeInt16BE(y1,8);w=10;
 for(const q of ends){o.writeUInt16BE(q,w);w+=2}w+=2;
 for(const f of F)o[w++]=f&(1|0x40);let a=0;for(const x of NX){o.writeInt16BE(x-a,w);a=x;w+=2}a=0;for(const y of Y){o.writeInt16BE(y-a,w);a=y;w+=2}
 glyphs.push(o.subarray(0,w))}
let off=0;const lo=Buffer.alloc((ng+1)*4),gl=[];glyphs.forEach((g,i)=>{lo.writeUInt32BE(off,i*4);const pad=(4-g.length%4)%4;gl.push(g,Buffer.alloc(pad));off+=g.length+pad});lo.writeUInt32BE(off,ng*4);
const head=Buffer.from(T.head);head.writeInt16BE(1,50);head.writeUInt32BE(0,8);const hhea=Buffer.from(T.hhea);hhea.writeUInt16BE(r(hhea.readUInt16BE(10)),10);
const lic='Changed from '+require('path').basename(inp)+': made '+(k<1?'narrower':k>1?'wider':'with figures of one width')+' for Bon Hockey. SIL Open Font License 1.1.';
const recs=[[0,lic],[1,name],[2,'Regular'],[4,name],[6,name.replace(/ /g,'')+'-Regular'],[13,'This Font Software is licensed under the SIL Open Font License, Version 1.1.'],[14,'https://openfontlicense.org']];
let st=[],so=0;const nt=Buffer.alloc(6+recs.length*12);nt.writeUInt16BE(recs.length,2);nt.writeUInt16BE(nt.length,4);
recs.forEach(([id,t],i)=>{const u=Buffer.from(t,'utf16le').swap16(),o=6+i*12;[3,1,0x409,id,u.length,so].forEach((x,j)=>nt.writeUInt16BE(x,o+j*2));st.push(u);so+=u.length});
const R={'OS/2':T['OS/2'],cmap:T.cmap,glyf:Buffer.concat(gl),head,hhea,hmtx:hm,loca:lo,maxp:T.maxp,name:Buffer.concat([nt,...st]),post:Buffer.from(T.post)};
{const p=R.post.subarray(0,32);p.writeUInt32BE(0x30000,0);R.post=p}
// Old glyph substitutions still fit (they only name glyphs), and give figures of one width.
if(T.GSUB)R.GSUB=T.GSUB;if(T.GDEF&&T.GSUB)R.GDEF=T.GDEF;
const tags=Object.keys(R).sort(),H=Buffer.alloc(12+tags.length*16);H.writeUInt32BE(0x10000,0);H.writeUInt16BE(tags.length,4);const es=Math.floor(Math.log2(tags.length)),sr=16<<es;H.writeUInt16BE(sr,6);H.writeUInt16BE(es,8);H.writeUInt16BE(tags.length*16-sr,10);
const sum=B=>{let s=0;const q=Buffer.concat([B,Buffer.alloc((4-B.length%4)%4)]);for(let i=0;i<q.length;i+=4)s=(s+q.readUInt32BE(i))>>>0;return s};
let at=H.length,bod=[];tags.forEach((t,i)=>{const B=R[t],o=12+i*16;H.write(t,o,'latin1');H.writeUInt32BE(sum(B),o+4);H.writeUInt32BE(at,o+8);H.writeUInt32BE(B.length,o+12);const pad=Buffer.alloc((4-B.length%4)%4);bod.push(B,pad);at+=B.length+pad.length});
const all=Buffer.concat([H,...bod]);const hp=12+tags.indexOf('head')*16;all.writeUInt32BE((0xB1B0AFBA-sum(all))>>>0,all.readUInt32BE(hp+8)+8);
fs.writeFileSync(out,all);console.log(out.split('/').pop(),all.length);
