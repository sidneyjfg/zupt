// recorta as cartelas em um PNG por item (Chrome headless). Uso: node tool/slice.js
const fs=require('fs'),cp=require('child_process'),path=require('path');
const src='design/sheets', out='assets/images/icons';
const sheets={
 'menu.png':[320,{house:[182,186,300],map:[513,190,300],stall:[842,193,300],gear:[177,510,296],back:[507,509,290],pause:[841,538,300],lock:[172,830,296],play:[509,824,280],gift:[839,832,316]}],
 'icones-t.png':[256,{chest:[187,190,320],bomb:[510,182,320],clock:[838,188,320],joker:[180,502,320],heart:[512,502,320],coin:[843,505,320],gem:[170,815,320],present:[506,822,320],trophy:[838,826,320]}],
 'lancadores.png':[430,{launcher0:[258,265,430],launcher1:[767,260,430],launcher2:[1280,263,430],launcher3:[260,745,430],launcher4:[770,755,430],launcher5:[1277,750,430]}],
};
for(const [file,[size,items]] of Object.entries(sheets)){
 const data=fs.readFileSync(path.join(src,file)).toString('base64');
 fs.writeFileSync('tool/slice.html',`<body><pre id="o"></pre><script>const i=new Image();i.onload=()=>{const r={};for(const [n,[x,y,d]] of Object.entries(${JSON.stringify(items)})){const c=document.createElement('canvas');c.width=c.height=${size};c.getContext('2d').drawImage(i,x-d/2,y-d/2,d,d,0,0,${size},${size});r[n]=c.toDataURL().split(',')[1]}o.textContent=JSON.stringify(r)};i.src='data:image/png;base64,${data}';</script>`);
 const dom=cp.execFileSync('C:/Program Files/Google/Chrome/Application/chrome.exe',['--headless=new','--disable-gpu','--virtual-time-budget=8000','--dump-dom','file:///'+path.resolve('tool/slice.html').replace(/\\/g,'/')],{maxBuffer:1e8,stdio:['ignore','pipe','ignore']}).toString();
 for(const [n,b] of Object.entries(JSON.parse(dom.match(/<pre id="o">(.*?)<\/pre>/s)[1]))) fs.writeFileSync(path.join(out,n+'.png'),Buffer.from(b,'base64'));
}
fs.unlinkSync('tool/slice.html');console.log(fs.readdirSync(out).join(' '));
