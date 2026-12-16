const M=require('./moteur.js');const T=require('./temoin.json');
const s=M.nouvelleSurvie(T.graine,T.mode);const tab=[];
for(const a of T.actions){const [c,x,y]=a;
 if(c==='j')M.matin(s);else if(c==='p')M.affronter(s,x);else if(c==='e')M.choisir(s,x);
 else if(c==='d')M.demonterSurvie(s,x);else if(c==='s')M.explorer(s,x,y);else if(c==='c')M.reconforter(s,x);
 else if(c==='k')M.fabriquer(s,x,y);else if(c==='m')M.deplacer(s,x,y);else if(c==='f')M.feu(s,x);
 else if(c==='n'){const j=s.jour;M.nuit(s);if([10,20,30].includes(j))tab.push([j,s.bois,s.vivres,s.pieces,M.presents(s).length,M.integrite(s)])}}
console.log(JSON.stringify(tab),M.fin(s),s.jour);
