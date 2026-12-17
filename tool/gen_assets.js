// gera os efeitos sonoros (WAV). Uso: node tool/gen_assets.js
const fs=require('fs');
const wav=(name,dur,fn)=>{const R=22050,n=Math.round(R*dur),b=Buffer.alloc(44+n*2);
 b.write('RIFF');b.writeUInt32LE(36+n*2,4);b.write('WAVEfmt ',8);b.writeUInt32LE(16,16);b.writeUInt16LE(1,20);b.writeUInt16LE(1,22);b.writeUInt32LE(R,24);b.writeUInt32LE(R*2,28);b.writeUInt16LE(2,32);b.writeUInt16LE(16,34);b.write('data',36);b.writeUInt32LE(n*2,40);
 let ph=0;for(let i=0;i<n;i++){const t=i/R,[f,a]=fn(t/dur);ph+=2*Math.PI*f/R;const env=Math.min(1,t*200)*Math.min(1,(dur-t)*40);b.writeInt16LE(Math.round(Math.sin(ph)*a*env*32767),44+i*2)}
 fs.writeFileSync(`assets/audio/${name}.wav`,b)};
wav('shot',.14,p=>[220+520*p,.25*(1-p)]);
wav('pop',.12,p=>[900-500*p,.4*(1-p)]);
wav('miss',.26,p=>[220-110*p,.35*(1-p)]);
wav('win',.7,p=>[[523,659,784,1047][Math.min(3,Math.floor(p*4))],.3*(1-p*.5)]);
wav('boom',.5,p=>[50+Math.random()*220*(1-p),.6*(1-p)]);
wav('crack',.1,p=>[1600+Math.random()*1800,.28*(1-p)]);
