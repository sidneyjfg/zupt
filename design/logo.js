// gera as 3 versões do Z (símbolo e assinatura) sem <text>
const fs=require('fs');
const Z='M46 56C88 50 132 60 180 54C214 50 222 74 196 92L76 170C40 194 46 214 90 208C134 202 170 214 212 206', INK='#2b1255', C=['#ff3b47','#33d649','#1e9bff','#ffd11a'];
const pts=[];
for(const [,cmd,args] of Z.matchAll(/([MCL])([^MCL]*)/g)){const v=args.match(/\d+/g).map(Number);
 if(cmd!=='C'){pts.push(v);continue}
 const a=pts[pts.length-1];for(let k=1;k<=60;k++){const u=k/60,w=1-u;pts.push([0,1].map(j=>w*w*w*a[j]+3*w*w*u*v[j]+3*w*u*u*v[2+j]+u*u*u*v[4+j]))}}
const len=[0];for(let i=1;i<pts.length;i++)len.push(len[i-1]+Math.hypot(pts[i][0]-pts[i-1][0],pts[i][1]-pts[i-1][1]));
const TOTAL=len[len.length-1];
const at=d=>{d=Math.min(d,TOTAL);let i=1;while(i<len.length-1&&len[i]<d)i++;const a=pts[i-1],b=pts[i],u=(d-len[i-1])/(len[i]-len[i-1]||1);return [(a[0]+(b[0]-a[0])*u).toFixed(1),(a[1]+(b[1]-a[1])*u).toFixed(1)]};
const path=(d,w,c,extra='')=>`<path d="${d}" fill="none" stroke="${c}" stroke-width="${w}" stroke-linecap="round" stroke-linejoin="round" ${extra}/>`;
const ball=(x,y,r,c)=>`<circle cx="${x}" cy="${y}" r="${r}" fill="${c}" stroke="${INK}" stroke-width="4"/><ellipse cx="${x-r*.32}" cy="${y-r*.38}" rx="${r*.3}" ry="${r*.2}" fill="#fff" opacity=".85"/>`;
const chain=(ds,r)=>ds.map((d,i)=>ball(...at(d).map(Number),r,C[i%3])).join('');
const shadow=(d,w)=>path(d,w,INK,'transform="translate(5 10)"');
const sym={
 tubo: shadow(Z,66)+path(Z,66,INK)+path(Z,52,'#fff')+path(Z,37,'#cdb6ff')+chain(Array.from({length:Math.floor(TOTAL/39)+1},(_,i)=>i*TOTAL/Math.floor(TOTAL/39)),15),
 corrente: [0,48,96,144,191,238,285,334,382,430,478].map((d,i)=>{const [x,y]=at(d).map(Number);return `<circle cx="${x+4}" cy="${y+8}" r="30" fill="${INK}"/>`+ball(x,y,27,C[i%3])}).join(''),
 bolha: shadow(Z,82)+path(Z,82,INK)+path(Z,66,'#8b2cf5')+path('M54 48H190',9,'#c79bff')+chain([22,82,142,202,262,322,382],15)
   +[0,45,90,135,180,225,270,315].map(a=>{const r=a*Math.PI/180;return path(`M${(204+26*Math.cos(r)).toFixed(1)} ${(194+26*Math.sin(r)).toFixed(1)}L${(204+40*Math.cos(r)).toFixed(1)} ${(194+40*Math.sin(r)).toFixed(1)}`,9,'#ffd11a')}).join('')+ball(204,194,20,'#ffd11a')
};
const letters=['M292 112V164Q292 196 323 196T354 164V112','M398 112V232M398 140C404 106 466 104 466 154S404 204 398 172','M520 74V168Q522 204 556 192M500 118H552'];
const word=letters.map(d=>shadow(d,52)).join('')+letters.map(d=>path(d,50,INK)).join('')+letters.map(d=>path(d,30,'#fff')).join('');
for(const [n,s] of Object.entries(sym)){
 fs.writeFileSync(n+'.svg',`<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 256 256">${s}</svg>`);
 fs.writeFileSync(n+'-lockup.svg',`<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 600 260">${s}${word}</svg>`);
}
fs.writeFileSync('logo.json',JSON.stringify({sym,word,Z}));
