// ícone do app: o mesmo Z com menos bolinhas, maiores
const fs=require('fs');
const Z='M46 56C88 50 132 60 180 54C214 50 222 74 196 92L76 170C40 194 46 214 90 208C134 202 170 214 212 206', INK='#2b1255';
const s=(w,c,e='')=>`<path d="${Z}" fill="none" stroke="${c}" stroke-width="${w}" stroke-linecap="round" stroke-linejoin="round" ${e}/>`;
const balls=[[56,55,'#ff3b47'],[118,56,'#33d649'],[182,56,'#1e9bff'],[136,131,'#ffd11a'],[78,208,'#33d649'],[140,208,'#1e9bff'],[204,207,'#ff3b47']]
 .map(([x,y,c])=>`<circle cx="${x}" cy="${y}" r="23" fill="${c}" stroke="${INK}" stroke-width="6"/><ellipse cx="${x-7}" cy="${y-9}" rx="7" ry="4.5" fill="#fff" opacity=".85"/>`).join('');
const z=s(78,INK,'transform="translate(5 10)"')+s(78,INK)+s(62,'#fff')+s(46,'#cdb6ff')+balls;
const svg=(bg,k)=>`<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1024 1024">${bg}<g transform="translate(${512-128*k} ${512-132*k}) scale(${k})">${z}</g></svg>`;
fs.writeFileSync('assets/icon/icon.svg',svg('<defs><linearGradient id="g" x1="0" y1="0" x2="0" y2="1"><stop stop-color="#b45cff"/><stop offset="1" stop-color="#5a14b8"/></linearGradient></defs><rect width="1024" height="1024" fill="url(#g)"/>',3.1));
fs.writeFileSync('assets/icon/foreground.svg',svg('',2.3));
