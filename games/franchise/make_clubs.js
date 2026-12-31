// Writes data/clubs.json: the made-up pro teams, and the schools of the basketball game's best known conferences.
const fs=require("fs");const L=JSON.parse(fs.readFileSync(process.argv[2]));
const pro={baseball:{name:"Bon League Baseball",short:"BLB",groups:["Home League","Away League"],clubs:`
0|East|BOS|Boston|Harbormen|0b2545|d64545
0|East|NYS|New York|Skyliners|1d2733|7fb4e6
0|East|BAL|Baltimore|Crabbers|c8501e|14213d
0|East|TAM|Tampa|Sunburns|a8231c|f4efe2
0|East|TOR|Toronto|Raccoons|2a3342|4fb3c9
0|Central|MAD|Madison|Curds|12294f|f2a922
0|Central|CHI|Chicago|Wind|16181d|b9c3cf
0|Central|CLE|Cleveland|Rustbelts|7a2e12|e9c46a
0|Central|DET|Detroit|Pistonheads|0f2f57|e8762c
0|Central|MIN|Minneapolis|Loons|143d36|e4e0d2
0|West|SEA|Seattle|Umbrellas|0b4f5c|c9d84a
0|West|OAK|Oakland|Longshoremen|1f5130|f3c844
0|West|LVH|Las Vegas|High Rollers|5b1030|e2c06a
0|West|HOU|Houston|Humidity|1e3a6e|ff8a3c
0|West|DAL|Dallas|Outlaws|1a2c66|cf3338
1|East|PHI|Philadelphia|Bells|7d1230|d9b45b
1|East|BRK|Brooklyn|Bridges|1545a6|f1efe6
1|East|WAS|Washington|Filibusters|a6192e|1c2c52
1|East|ATL|Atlanta|Peaches|b93b2f|ffc49b
1|East|MIA|Miami|Iguanas|0a5b57|ff6f91
1|Central|STL|St. Louis|Arches|b01e34|f0d9a0
1|Central|MIL|Milwaukee|Kegs|2b1d52|e9b949
1|Central|CIN|Cincinnati|Riverboats|c0202f|f5f2ea
1|Central|PIT|Pittsburgh|Steelworkers|17181b|f4c430
1|Central|KCP|Kansas City|Pitmasters|1c4aa0|e7dcc0
1|West|LAG|Los Angeles|Gridlock|0f56b3|ffffff
1|West|SFF|San Francisco|Fog|3b4653|ff7a2f
1|West|SDS|San Diego|Sea Lions|4a2c17|f6c445
1|West|DEN|Denver|Altitude|3a1f6b|b9c0c9
1|West|PHX|Phoenix|Dry Heat|8c1d2f|45c2bd`},
football:{name:"Bon Football League",short:"BFL",groups:["Ground Conference","Air Conference"],clubs:`
0|North|MAD|Madison|Curds|12294f|f2a922
0|North|CHI|Chicago|Wind|16181d|b9c3cf
0|North|DET|Detroit|Pistonheads|0f2f57|e8762c
0|North|MIN|Minneapolis|Frostbite|3b2170|9fdcf2
0|South|TAM|Tampa|Sunburns|a8231c|f4efe2
0|South|ATL|Atlanta|Peaches|b93b2f|ffc49b
0|South|NOK|New Orleans|Krewe|3c1a5e|d6b04c
0|South|CHA|Charlotte|Bankers|0b4a5e|a9c7cf
0|East|NYS|New York|Skyscrapers|1c3f94|d43a3a
0|East|PHI|Philadelphia|Rowdies|0c4a3e|b8c2c6
0|East|WAS|Washington|Motorcade|5f1a22|e9b13b
0|East|DAL|Dallas|Outlaws|1a2c66|c3cbd6
0|West|LAS|Los Angeles|Stuntmen|1440a0|f6c62f
0|West|SFF|San Francisco|Fog|8f1c22|c9ab74
0|West|SEA|Seattle|Downpour|0d2b45|7bd444
0|West|PHX|Phoenix|Dry Heat|8c1d2f|f2ede2
1|North|PIT|Pittsburgh|Ironworkers|17181b|f4c430
1|North|CLE|Cleveland|Muskies|4a2412|f07a23
1|North|CIN|Cincinnati|Riverboats|c2410c|141414
1|North|BAL|Baltimore|Crabbers|2a1759|c9a24a
1|South|HOU|Houston|Wildcatters|0c2340|c8303a
1|South|NAS|Nashville|Strings|17335c|6db7ec
1|South|IND|Indianapolis|Pit Crew|0f3f8c|f2f4f7
1|South|JAX|Jacksonville|Swampers|0a5c63|d8a83a
1|East|BUF|Buffalo|Snowplows|15439c|d83a3a
1|East|BOS|Boston|Harbormen|0b2545|c93b3b
1|East|MIA|Miami|Iguanas|087f83|ff8a4a
1|East|NJT|New Jersey|Turnpikes|14532d|f4f4ef
1|West|KCP|Kansas City|Pitmasters|b81f2e|f4bd3a
1|West|DEN|Denver|Altitude|0f2850|f26a21
1|West|LVH|Las Vegas|High Rollers|1a1b1e|bfc4c9
1|West|SDS|San Diego|Sea Lions|0b6cb0|f7c52e`}};
const out={};
for(const s in pro)out[s+"_pro"]={name:pro[s].name,short:pro[s].short,groups:pro[s].groups,clubs:pro[s].clubs.trim().split("\n").map(l=>{const[g,d,id,city,name,a,b]=l.split("|");return{id,city,name,group:+g,division:d,primary:a,secondary:b,level:0}})};
const pick={baseball:["SXC","ABC","B12","BFC","BTC","PUP"],football:["SXC","BTC","B12","ABC","PUP","MDC"]};
for(const s in pick){const C=pick[s].map(id=>L.conferences.find(c=>c.id==id));
out[s+"_college"]={name:"College "+s[0].toUpperCase()+s.slice(1),short:"COLLEGE",groups:C.map(c=>c.short),slogans:C.map(c=>s=="football"&&c.id=="MDC"?"Peak football. Peak interest rates.":c.slogan),clubs:L.teams.filter(t=>pick[s].includes(t.conference)).map(t=>({id:t.id,city:t.school,name:t.name,group:pick[s].indexOf(t.conference),division:"",primary:t.primary.slice(1),secondary:t.secondary.slice(1),level:t.prestige,state:t.state}))};}
fs.writeFileSync(process.argv[3],JSON.stringify(out,null,"\t").replace(/\n\t{4,}/g," ").replace(/ ?\n\t{3}\}/g," }"));
for(const k in out)console.log(k,out[k].clubs.length,out[k].groups.join(", "));
const N=JSON.parse(fs.readFileSync(process.argv[2].replace("league.json","names.json")));console.log(JSON.stringify(N.towns).slice(0,300));
