// pravopis.mjs [jazyky] – kontrola pravopisu všetkých textov hry (treba: npm i hunspell-asm dictionary-sk dictionary-cs dictionary-de dictionary-en dictionary-pl dictionary-hu)
import fs from 'fs'; import {createRequire} from 'module'; const require=createRequire(import.meta.url);
const {loadModule}=require('hunspell-asm');
const D='../../godot/data/preklady/';
const f=await loadModule();
const T={}; for(const j of ['cs','de','en','pl','hu']) T[j]=JSON.parse(fs.readFileSync(D+j+'.json','utf8'));
T.sk=Object.fromEntries(Object.keys(T.cs).map(k=>[k,k]));
const only=process.argv.slice(2);
for(const j of (only.length?only:['sk','cs','de','en','pl','hu'])){
  const a=f.mountBuffer(fs.readFileSync(`node_modules/dictionary-${j}/index.aff`),'a.aff'), d=f.mountBuffer(fs.readFileSync(`node_modules/dictionary-${j}/index.dic`),'a.dic');
  const h=f.create(a,d); const zle={};
  for(const [k,v] of Object.entries(T[j])){
    let t=String(v).replace(/\[\/?[a-z_]+(=[^\]]*)?\]/g,' ').replace(/%[0-9.]*[sdf]|%%/g,' ').replace(/\{kl:[a-z_]+\}|\{N\}/g,' ');
    let vs=[t]; if(t.includes('{')) vs=[t.replace(/\{([^|{}]*)\|([^{}]*)\}/g,'$1'),t.replace(/\{([^|{}]*)\|([^{}]*)\}/g,'$2')];
    for(const x of vs) for(let w of x.match(/[\p{L}][\p{L}'’\-]*[\p{L}]|[\p{L}]/gu)||[]){
      w=w.replace(/’/g,"'"); if(w.length<2||/^[A-Z0-9]+$/.test(w)&&w.length<4) continue;
      const ok=h.spell(w)||h.spell(w.toLowerCase())||(w===w.toUpperCase()&&h.spell(w[0]+w.slice(1).toLowerCase()))||(w.includes('-')&&w.split('-').every(q=>!q||h.spell(q)||h.spell(q.toLowerCase())));
      if(!ok) (zle[w]??=[]).push(v);
    }}
  console.log(`=== ${j}: ${Object.keys(zle).length}`);
  for(const [w,v] of Object.entries(zle).sort()) console.log(w+' | '+h.suggest(w).slice(0,3).join(',')+' | '+String(v[0]).replace(/\n/g,' ').slice(0,90));
}
