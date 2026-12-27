import { mkdirSync, writeFileSync } from "node:fs";
import { fileURLToPath } from "node:url";
import { join } from "node:path";

function crc32(data) {
  let acc = 0xffffffff;
  for (const v of data) {
    acc ^= v;
    for (let i = 0; i < 8; i++) acc = (acc >>> 1) ^ ((acc & 1) ? 0xedb88320 : 0);
  }
  return (acc ^ 0xffffffff) >>> 0;
}

function passArt(key) {
  const palette = ['29263F','FFFAE6','FFFFFF','F86D50','FF9F61','FFDA5F','69DEC0','55A4FA',
    '4872D9','C099FF','FE7DA1','B13C65','80C5E8','346481','E6CA9C','E49744','335281','148980','F9B599','E9B0FF'];
  const ground = {fine:12,paint:6,artist:5,titleComet:9,paperPeach:18,nameLagoon:6,frameStar:8};
  const data = new Uint8Array(64 * 64).fill(ground[key]);
  function dot(x,y,c){if(x>=0 && x<64 && y>=0 && y<64) data[y*64+x]=c;}
  function box(x,y,w,h,c){for(let yy=y;yy<y+h;yy++)for(let xx=x;xx<x+w;xx++)dot(xx,yy,c);}
  function disk(x,y,r,c){for(let dy=-r;dy<=r;dy++)for(let dx=-r;dx<=r;dx++)if(dx*dx+dy*dy<=r*r)dot(x+dx,y+dy,c);}
  function path(coords,c){
    for(let y=0;y<64;y++)for(let x=0;x<64;x++){
      let inside=false;
      for(let i=0,j=coords.length-2;i<coords.length;j=i,i+=2){
        const xi=coords[i],yi=coords[i+1],xj=coords[j],yj=coords[j+1];
        if((yi>y)!=(yj>y) && x<(xj-xi)*(y-yi)/(yj-yi)+xi)inside=!inside;
      }
      if(inside)dot(x,y,c);
    }
  }
  function star(x,y,r,c){
    for(let j=-r;j<=r;j++)for(let i=-r;i<=r;i++)
      if((Math.abs(i)+1)*(Math.abs(j)+1)<=r+1)dot(x+i,y+j,c);
  }
  function badge(x,y,w,h,c,e=0){
    box(x+2,y,w-4,h,e);box(x,y+2,w,h-4,e);box(x+2,y+2,w-4,h-4,c);
  }
  function cat(x,y,z) {
    const grid=['..##........##..','..#a#......#b#..','..#aa######bb#..','..#aaaaabbbbb#..',
    '.#aaaaaabbbbbb#.','.#aa#aaabb#bbb#.','.#aa#aaabb#bbb#.','.#ccaa#ww#bbcc#.','..#aaww##wwbb#..',
    '...##wwwwww##...','..#aa######bb#..','..###......###..'];
    grid.forEach((row,j)=>[...row].forEach((m,i)=>{if(m!=='.')box(x+i*z,y+j*z,z,z,({'#':0,a:4,b:12,c:10,w:1})[m]);}));
  }
  for(let y=0;y<64;y+=7)for(let x=0;x<64;x+=7)dot(x+(y%2)*3,y,1);
  disk(32,32,28,0);disk(32,32,27,1);disk(32,32,25,ground[key]);
  if(key==='fine'){
    path([10,54,14,37,39,12,45,12,53,20,53,26,28,51],0);
    path([14,50,17,39,26,48],1);
    path([17,46,20,49,13,51],0);
    path([18,37,35,20,45,30,28,47],5);
    path([19,38,36,21,38,23,21,40],1);
    path([26,45,43,28,45,30,28,47],15);
    path([37,18,39,16,49,26,47,28],1);
    path([40,15,44,15,50,21,50,25],3);
    box(35,42,9,9,0);box(37,44,5,5,1);
    star(19,21,6,2);star(47,37,3,2);
  } else if(key==='paint'){
    disk(31,32,21,0);disk(31,31,18,14);disk(31,30,17,1);
    disk(44,39,8,0);disk(46,40,7,6);box(44,35,9,9,6);
    for(let [x,y,c] of [[19,31,10],[25,21,3],[36,21,5],[42,29,17],[23,42,8],[33,44,9]]){
      disk(x,y,4,c);box(x-2,y-2,2,2,2);
    }
    disk(31,33,5,0);disk(31,34,3,6);star(48,15,4,2);star(15,45,4,2);
  } else if(key==='artist'){
    cat(8,17,3);
    path([24,10,30,13,32,8,35,13,41,10,39,19,26,19],0);
    path([27,14,31,16,32,12,34,16,38,14,37,17,28,17],3);
    star(13,17,4,2);star(50,19,5,2);
  } else if (key==='titleComet'){
    path([9,39,25,17,44,15,51,27,46,43,21,54,24,45,12,48,18,39],0);
    path([14,36,26,20,43,18,47,28,43,41,25,50,30,40,17,45,24,35],3);
    path([17,36,30,21,42,24,29,35,22,39,27,31],5);
    path([37,8,43,18,56,19,47,29,49,42,37,36,25,42,27,29,18,19,31,18],0);
    path([37,14,42,21,50,22,44,28,45,37,37,33,29,37,30,28,24,22,33,21],5);
    box(33,25,2,4,0);box(40,25,2,4,0);star(14,24,4,2);star(46,47,5,2);
  } else if(key==='paperPeach'){
    badge(15,11,35,43,14);badge(15,10,35,41,1);box(19,14,27,33,3);box(21,14,25,31,4);
    for(let j=16;j<48;j+=7){box(12,j,10,4,0);box(13,j+1,7,1,2);}
    badge(25,20,18,15,1);box(28,24,12,2,0);box(28,28,8,2,0);
    box(37,39,6,12,0);box(39,39,2,9,6);star(49,13,4,2);star(11,42,3,2);
  } else if(key==='nameLagoon'){
    badge(10,18,45,32,0);badge(10,16,45,32,12);box(12,20,41,22,1);cat(10,25,1);
    box(28,26,20,3,0);box(28,32,13,3,17);badge(27,10,11,12,5);box(30,14,5,3,0);
    star(50,16,5,2);star(18,49,4,2);
  } else {
    badge(12,12,40,42,0);badge(12,10,40,42,5);box(16,14,32,34,0);box(18,16,28,30,8);
    disk(26,24,5,1);path([18,40,25,32,30,37,38,28,46,37,46,46,18,46],6);
    path([18,44,29,39,33,43,39,37,46,42,46,46,18,46],17);
    star(44,20,10,0);star(44,20,8,1);star(14,43,6,2);star(37,27,3,2);
  }
  return {data,palette};
}
function iconPng(art,scale=8) {
  const width=64*scale,out=[137,80,78,71,13,10,26,10];
  const u32=n=>[n>>>24,(n>>>16)&255,(n>>>8)&255,n&255];
  const append=bytes=>{for(const b of bytes)out.push(b)};
  function chunk(name,data){
    const code=[...name].map(c=>c.charCodeAt(0));
    append(u32(data.length));append(code);append(data);append(u32(crc32(code.concat(data))));
  }
  chunk("IHDR",[...u32(width),...u32(width),8,3,0,0,0]);
  chunk("PLTE",art.palette.flatMap(c=>[0,2,4].map(i=>parseInt(c.slice(i,i+2),16))));
  const raw=[];
  for(let y=0;y<width;y++){raw.push(0);for(let x=0;x<width;x++)raw.push(art.data[Math.floor(y/scale)*64+Math.floor(x/scale)]);}
  let a=1,b=0; const z=[120,1];
  for(let i=0;i<raw.length;i+=60000){
    const n=Math.min(raw.length-i,60000);
    z.push(i+n===raw.length?1:0,n&255,n>>8,~n&255,(~n>>8)&255);
    for(let j=0;j<n;j++){const x=raw[i+j];a=(a+x)%65521;b=(b+a)%65521;z.push(x);}
  }
  z.push(...u32((b<<16)|a));chunk("IDAT",z);chunk("IEND",[]);
  return new Uint8Array(out);
}

const dest = fileURLToPath(new URL("../dist/passes/", import.meta.url));
mkdirSync(dest, { recursive: true });
for (const key of ["fine","paint","artist","titleComet","paperPeach","nameLagoon","frameStar"]) {
  writeFileSync(join(dest, key + ".png"), iconPng(passArt(key)));
}
console.log("Wrote 7 original 512×512 pass icons to", dest);
