// genere des parties au hasard (actions plausibles) et l'etat apres chaque nuit : sert d'oracle pour le portage Swift
const M=require('./moteur.js');
function graine(n){let x=n*2654435761>>>0;return()=>{x^=x<<13;x>>>=0;x^=x>>>17;x^=x<<5;x>>>=0;return x/4294967296}}
const etat=s=>[s.jour,s.bois,s.vivres,s.pieces,s.act,s.demonte.join(''),s.gens.map(g=>g.coeur+'.'+g.piece+'.'+g.parti).join(','),s.objets.join('+'),s.calfeutre.join('+'),s.visites.join('')].join('|');
const parties=[];
for(let k=0;k<300;k++){
 const R=graine(k+7),mode=['doux','normal','rude'][k%3],g=(R()*1e9|0)-(k%2?5e8:0);
 const s=M.nouvelleSurvie(g,mode),act=[],etats=[];
 const ids=M.GENS.map(x=>x.id);
 while(!M.finie(s)){
  act.push(['j']);M.matin(s);
  if(M.pillards(s)){const c=R()<.5?'donner':'refuser';act.push(['p',c]);M.affronter(s,c)}
  if(M.evenement(s)){const c=R()<.5?0:1;if(M.possible(s,c)){act.push(['e',c]);M.choisir(s,c)}}
  for(let i=0;i<5;i++){const t=R();
   if(t<(k%2?(s.bois<10?.5:.05):.3)){const p=R()*12|0;act.push(['d',p]);M.demonterSurvie(s,p)}
   else if(t<.5){const id=ids[R()*12|0],l=R()*6|0;act.push(['s',id,l]);M.explorer(s,id,l)}
   else if(t<.65){const o=M.OBJETS[R()*6|0].id,p=R()*12|0;act.push(['k',o,p]);M.fabriquer(s,o,p)}
   else if(t<.8){const id=ids[R()*12|0];act.push(['c',id]);M.reconforter(s,id)}
   else {const id=ids[R()*12|0],p=R()*12|0;if(M.la(s,id)){act.push(['m',id,p]);M.deplacer(s,id,p)}}}
  if(k%2){ // joueur soigneux : regroupe et chauffe les pieces habitees
   const occ=[...new Set(M.presents(s).map(x=>x.piece))].filter(p=>M.habitable(s,p));
   for(const p of occ){act.push(['f',p]);M.feu(s,p)}
  } else {const nf=R()*6|0;for(let i=0;i<nf;i++){const p=R()*12|0;act.push(['f',p]);M.feu(s,p)}}
  act.push(['n']);M.nuit(s);etats.push(etat(s));
 }
 parties.push({graine:g,mode,actions:act,etats,fin:M.fin(s),integrite:M.integrite(s)});
}
require('fs').writeFileSync('parties_js.json',JSON.stringify(parties));
console.log(parties.length,'parties',parties.reduce((a,p)=>a+p.actions.length,0),'actions', [...new Set(parties.map(p=>p.fin))]);
