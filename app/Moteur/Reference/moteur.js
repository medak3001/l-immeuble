
/* L'Immeuble : moteur de règles, sans affichage. Même graine = même partie. */
const REG={jours:30,actions:3,coeurMax:5,coeurDepart:4,bois:12,vivres:16,poele:4,places:3,
 gain:[5,4,4],isol:[3,3,2,0],chaud:5,dessus:2,cote:1,corps:.5,sortie:4,bon:4};
const GENS=[
 {id:'odile',nom:'Odile',role:'Ancienne gardienne',piece:1,don:'Remonte le moral de 2 au lieu de 1'},
 {id:'gaston',nom:'Gaston',role:'Retraité, et son chat Réglisse',piece:0,don:'Le chat tient chaud : 1 degré de plus dans sa pièce'},
 {id:'marius',nom:'Marius',role:'Menuisier',piece:2,don:'Deux bois de plus par démontage'},
 {id:'ines',nom:'Inès',role:'Infirmière',piece:3,don:'Dans sa pièce, on perd un coeur au plus par nuit'},
 {id:'bako',nom:'Bako',role:'Cuisinier',piece:4,don:'La soupe coûte un vivre de moins'},
 {id:'lila',nom:'Lila',role:'Violoncelliste',piece:5,don:'Sa pièce gagne un coeur un soir sur trois'},
 {id:'fournier',nom:'M. Fournier',role:'Horloger',piece:6,don:'Le premier poêle coûte un bois de moins'},
 {id:'sofia',nom:'Sofia',role:'Livreuse',piece:7,don:'Sort sans se fatiguer, rapporte 2 vivres de plus là où il y en a'},
 {id:'karim',nom:'Karim',role:'Instituteur',piece:8,don:'Rapporte 2 bois de plus quand il sort'},
 {id:'victor',nom:'Victor',role:'Propriétaire',piece:9,don:'Réserve cachée : 6 bois dès le jour 10'},
 {id:'petrov',nom:'Mme Petrov',role:'Couturière',piece:10,don:'Rideaux doublés : 2 degrés de plus dans sa pièce'},
 {id:'pablo',nom:'Pablo',role:'Couvreur',piece:11,don:'Le dernier étage perd moins de chaleur, rapporte 1 métal de plus quand il sort'}];
const PIECES=['Salon du rez-de-chaussée','Loge','Atelier','Cabinet','Cuisine','Salle de musique','Horlogerie','Studio','Salle de classe','Grand appartement','Salon de couture','Mansarde'];
/* effets : b bois, v vivres, c coeur de tous, a actions du jour, u coeur d'un voisin au hasard, f froid du soir, d pièce abîmée */
const EVTS=[
 ['Le piano de la cour','Un piano abandonné sous la neige. Il chaufferait trois soirs.',['Le débiter',{b:7,c:-1}],['Le rentrer et jouer',{a:-1,c:1}]],
 ['La canalisation','Un tuyau a gelé dans le mur du deuxième.',['Ouvrir le mur',{a:-1}],['Attendre le dégel',{d:1}]],
 ['Un camion en panne','Le chauffeur échange des conserves contre du bois.',['Donner 5 bois',{b:-5,v:8}],['Garder le bois',{}]],
 ['La fenêtre du palier','Le vent a fait sauter un carreau.',['Clouer une planche',{b:-3}],['Pendre une couverture',{f:1}]],
 ['Dispute à l’étage','Deux voisins s’accusent d’avoir pris une ration.',['Doubler la soupe ce soir',{v:-4,c:1}],['Laisser passer',{u:-1}]],
 ['La cave inondée','Des caisses flottent. L’eau est glacée.',['Descendre les chercher',{v:6,u:-1}],['Fermer la trappe',{}]],
 ['Les petits voisins','Des enfants d’en face demandent de quoi se chauffer.',['Leur donner 4 bois',{b:-4,c:1}],['Expliquer que non',{u:-1}]],
 ['L’horloge arrêtée','L’horloge du hall ne donne plus l’heure.',['La remonter ensemble',{a:-1,c:1}],['La brûler',{b:4,u:-1}]],
 ['Neige lourde','Le toit plie sous la neige.',['Déneiger',{a:-1}],['Laisser la neige isoler',{f:-1,d:1}]],
 ['Une chienne au portail','Elle est maigre et douce. Elle attend.',['La faire entrer',{v:-3,c:1}],['Lui donner un os',{v:-1}]],
 ['Le vieux journal','Une pile de journaux de 1962, secs comme du foin.',['Allumer avec',{b:3}],['Les lire à voix haute',{u:2}]],
 ['Le boulanger','Son four tient encore. Il manque de bois.',['Porter 4 bois',{b:-4,v:7}],['Passer son chemin',{}]],
 ['Anniversaire','Quelqu’un a un an de plus aujourd’hui.',['Faire un gâteau',{v:-3,c:1}],['Chanter, simplement',{u:1}]],
 ['La rampe d’escalier','Chêne massif, quatre étages.',['La scier',{b:9,c:-1}],['La garder',{u:1}]],
 ['Bruits au grenier','Des pigeons ont trouvé l’abri avant vous.',['Les laisser',{u:1}],['Récupérer les vieux nids',{b:3}]],
 ['Grand soleil','Le premier ciel bleu depuis des jours.',['Sécher le linge et le bois',{b:3}],['Tous sur le toit',{c:1,a:-1}]],
 ['La boîte aux lettres','Du courrier est arrivé, sans que personne sache comment.',['Le distribuer',{c:1,a:-1}],['Plus tard',{}]],
 ['Les rideaux du hall','Du velours épais, trois mètres de haut.',['En faire des couvertures',{c:1,d:1}],['Les laisser',{f:-1}]],
 ['Échange de palier','L’immeuble voisin propose du riz contre des outils.',['Échanger',{v:6,a:-1}],['Refuser',{}]],
 ['Le poêle fume','La suie bouche le conduit principal.',['Ramoner',{a:-1}],['Forcer le tirage',{b:-4}]]];
const METEO=(j,pente=.22)=>3+Math.round(j*pente)+[0,0,1,0,-1,0,2][j%7]; // froid du soir, 3 à 10
function alea(g){return()=>{g|=0;g=g+0x6D2B79F5|0;let t=Math.imul(g^g>>>15,1|g);t=t+Math.imul(t^t>>>7,61|t)^t;return((t^t>>>14)>>>0)/4294967296}}
function nouvelle(graine){const r=alea(graine),ordre=EVTS.map((_,i)=>i);
 for(let i=ordre.length-1;i>0;i--){const k=r()*(i+1)|0;[ordre[i],ordre[k]]=[ordre[k],ordre[i]]}
 return{graine,r,jour:1,bois:REG.bois,vivres:REG.vivres,act:REG.actions,demonte:Array(12).fill(0),feux:[],froidBonus:0,vus:[],ordre,
  gens:GENS.map(g=>({id:g.id,piece:g.piece,coeur:REG.coeurDepart,parti:0})),fait:{},journal:[]}}
/* quand une pièce devient inhabitable, ses occupants vont dans la plus proche qui a de la place ; sinon ils restent dans la cage d'escalier (la même pièce, glaciale) */
function reloger(s,p){dans(s,p).forEach(g=>{const c=s.demonte.map((d,i)=>i).filter(i=>i!==p&&s.demonte[i]<3&&dans(s,i).length<REG.places).sort((a,b)=>dist(a,p)-dist(b,p))[0];if(c!==undefined)g.piece=c})}
const dist=(a,b)=>Math.abs((a/3|0)-(b/3|0))+Math.abs(a%3-b%3);
const la=(s,id)=>s.gens.find(g=>g.id===id&&!g.parti);
const presents=s=>s.gens.filter(g=>!g.parti);
const dans=(s,p)=>presents(s).filter(g=>g.piece===p);
const coeur=(g,n)=>{g.coeur=Math.max(0,Math.min(REG.coeurMax,g.coeur+n))};
/* Un événement un jour sur deux, dès le jour 2 */
const evenement=s=>s.jour%2===0?EVTS[s.ordre[(s.jour/2-1)%EVTS.length]]:null;
function choisir(s,k){const e=evenement(s)[2+k][1];s.bois=Math.max(0,s.bois+(e.b||0));s.vivres=Math.max(0,s.vivres+(e.v||0));
 s.act=Math.max(0,s.act+(e.a||0));s.froidBonus+=e.f||0;if(e.c)presents(s).forEach(g=>coeur(g,e.c));
 if(e.u){const p=presents(s);if(p.length)coeur(p[s.r()*p.length|0],e.u)}
 if(e.d){const p=s.demonte.map((d,i)=>d<3?i:-1).filter(i=>i>=0);if(p.length){const q=p[s.r()*p.length|0];s.demonte[q]++;if(s.demonte[q]>2)reloger(s,q)}}}
const possible=(s,k)=>{const e=evenement(s)[2+k][1];return s.bois+(e.b||0)>=0&&s.vivres+(e.v||0)>=0&&s.act+(e.a||0)>=0};
function demonter(s,p){if(!s.act||s.demonte[p]>2)return 0;const n=REG.gain[s.demonte[p]]+(la(s,'marius')?2:0);s.act--;s.demonte[p]++;s.bois+=n;if(s.demonte[p]>2)reloger(s,p);
 const h=GENS.find(g=>g.piece===p),o=la(s,h.id);if(o)coeur(o,-1);return n}
/* une seule sortie par jour ; celui qui sort rentre gelé et perd un coeur, sauf Sofia */
function sortir(s,id){const g=la(s,id);if(!s.act||s.sorti||!g||g.coeur<2&&id!=='sofia')return 0;s.act--;s.sorti=1;const v=REG.sortie+(s.r()*3|0)+(id==='sofia'?2:0),b=(s.r()*2|0)+(id==='karim'?3:0);s.vivres+=v;s.bois+=b;if(id!=='sofia')coeur(g,-1);return{v,b}}
function reconforter(s,id){const g=la(s,id);if(!s.act||!g||s.vus.includes(id))return[];s.act--;s.vus.push(id);coeur(g,la(s,'odile')?2:1);return[g.id]}
const habitable=(s,p)=>s.demonte[p]<3;
function deplacer(s,id,p){if(!habitable(s,p)||dans(s,p).length>=REG.places)return false;la(s,id).piece=p;return true}
const coutFeu=s=>Math.max(0,s.feux.length*REG.poele-(s.feux.length&&la(s,'fournier')?1:0));
function feu(s,p){if(!habitable(s,p))return false;const i=s.feux.indexOf(p);if(i>=0){s.feux.splice(i,1);return true}s.feux.push(p);if(coutFeu(s)>s.bois){s.feux.pop();return false}return true}
const froid=s=>Math.max(1,METEO(s.jour,s.pente)+s.froidBonus);
const soupe=s=>Math.max(1,Math.ceil(presents(s).length/3)+2-(la(s,'bako')?1:0)-(s.objets&&s.objets.includes('filtre')?1:0));
/* degrés ressentis : 4 et plus on reprend un coeur, 0 ou 1 stable, négatif on en perd un, sous -5 on en perd deux */
function degres(s,p){const e=p/3|0,c=p%3,f=q=>s.feux.includes(q);let t=REG.isol[s.demonte[p]]-froid(s)+dans(s,p).length*REG.corps;
 if(f(p))t+=REG.chaud;if(e&&f(p-3))t+=REG.dessus;if(e&&s.demonte[p-3]>2)t--;if(c&&f(p-1))t+=REG.cote;if(c<2&&f(p+1))t+=REG.cote;
 if(dans(s,p).some(g=>g.id==='gaston'))t++;if(dans(s,p).some(g=>g.id==='petrov'))t+=2;if(e===3)t-=la(s,'pablo')?0:1;if(s.calfeutre&&s.calfeutre.includes(p))t++;return Math.floor(t)+1}
function nuit(s){const faim=s.vivres<soupe(s);s.bois-=coutFeu(s);s.vivres=Math.max(0,s.vivres-soupe(s));
 const bilan=presents(s).map(g=>{const t=degres(s,g.piece);let d=t>=REG.bon?1:t>=0?0:t>=-5?-1:-2;if(faim)d--;if(d<-1&&dans(s,g.piece).some(x=>x.id==='ines'))d=-1;return[g,d]});
 if(la(s,'lila')&&s.jour%3===0){const p=la(s,'lila').piece;bilan.forEach(b=>{if(b[0].piece===p)b[1]++})}
 const avant=bilan.map(([g,d])=>{const a=g.coeur;coeur(g,d);return{id:g.id,d:g.coeur-a}});
 const partis=presents(s).filter(g=>g.coeur<=0);partis.forEach(g=>g.parti=s.jour);
 s.jour++;s.act=REG.actions;s.sorti=0;s.vus=[];s.feux=[];s.froidBonus=0;let note='';if(s.jour===10&&la(s,'victor')){s.bois+=6;note='Victor avoue une réserve cachée : 6 bois.'}
 return{faim,bilan:avant,partis:partis.map(g=>g.id),note}}
const integrite=s=>Math.round(100-s.demonte.reduce((a,b)=>a+b,0)/36*100);
const finie=s=>s.jour>REG.jours||!presents(s).length;
function fin(s){const n=presents(s).length,i=integrite(s);return !n?'vide':n>=10&&i>=25?'printemps':n>=9?'carcasse':n>=5?'fidele':'murs'}
if(typeof module!=='undefined')module.exports={REG,GENS,PIECES,EVTS,METEO,nouvelle,la,presents,dans,habitable,evenement,choisir,possible,demonter,sortir,reconforter,deplacer,coutFeu,feu,froid,soupe,degres,nuit,integrite,finie,fin};
/* Couche survie : sorties en ville, fabrication, menaces. S'ajoute au moteur de base sans le modifier. */
const LIEUX=[
 {id:'epicerie',nom:'Épicerie',visites:4,v:[5,8],b:[0,0],p:[0,1],risque:.15},
 {id:'ecole',nom:'École',visites:3,v:[2,4],b:[3,5],p:[0,1],risque:.1},
 {id:'quincaillerie',nom:'Quincaillerie',visites:4,v:[0,1],b:[1,2],p:[3,5],risque:.2},
 {id:'pharmacie',nom:'Pharmacie',visites:2,v:[1,2],b:[0,0],p:[0,1],risque:.25,soin:2},
 {id:'chantier',nom:'Chantier',visites:3,v:[0,0],b:[6,9],p:[2,3],risque:.4},
 {id:'parc',nom:'Parc',visites:99,v:[1,3],b:[0,2],p:[0,0],risque:.05}];
const OBJETS=[
 {id:'filtre',nom:'Filtre à eau',p:4,effet:'La soupe coûte un vivre de moins'},
 {id:'pieges',nom:'Pièges à pigeons',p:5,effet:'Un vivre chaque matin'},
 {id:'calfeutrage',nom:'Calfeutrage',p:4,effet:'Un degré ressenti de plus dans la pièce choisie. Plusieurs fois, une fois par pièce',multiple:true},
 {id:'raquettes',nom:'Raquettes',p:5,effet:'Plus aucune blessure en ville, mais sortir coûte toujours un coeur'},
 {id:'barricade',nom:'Barricade du hall',p:6,effet:'Les pillards repartent les mains vides'},
 {id:'radio',nom:'Radio à manivelle',p:4,effet:'Menaces annoncées 4 jours avant au lieu de 1'}];
const PILLARDS={coeurs:2,cibles:4};
const MODES={doux:{pente:.16,tempete:1,don:4,bois:18,vivres:24,coeur:5},normal:{pente:.22,tempete:2,don:7,bois:12,vivres:16,coeur:4},rude:{pente:.28,tempete:3,don:7,bois:12,vivres:16,coeur:4}};
function nouvelleSurvie(graine,mode='normal'){const s=nouvelle(graine),o=MODES[mode];Object.assign(s,{mode,pente:o.pente,bois:o.bois,vivres:o.vivres});s.gens.forEach(g=>g.coeur=o.coeur);const r=alea(graine^0x5bd1e995);s.r2=r;s.pieces=2;s.objets=[];s.calfeutre=[];s.visites=LIEUX.map(l=>l.visites);
 const a=b=>b+(r()*3|0);s.menaces=[{j:a(7),t:'tempete'},{j:a(12),t:'pillards'},{j:a(17),t:'tempete'},{j:a(21),t:'pillards'},{j:a(26),t:'tempete'}];return s}
const entre=(s,[a,b])=>a+(s.r2()*(b-a+1)|0);
const aObjet=(s,id)=>s.objets.includes(id);
/* une tempête dure 2 jours : aucune sortie, et du froid en plus selon le mode */
const tempete=s=>s.menaces.some(m=>m.t==='tempete'&&(s.jour===m.j||s.jour===m.j+1));
const pillards=s=>s.menaces.some(m=>m.t==='pillards'&&s.jour===m.j);
const annonce=s=>s.menaces.filter(m=>m.j>s.jour&&m.j-s.jour<=(aObjet(s,'radio')?4:1));
/* à appeler une fois au début de chaque journée, avant l'événement */
function matin(s){if(tempete(s))s.froidBonus+=MODES[s.mode].tempete;if(aObjet(s,'pieges'))s.vivres++}
/* choix : 'donner' (vivres d'abord, puis bois) ou 'refuser' ; la barricade règle tout */
function affronter(s,choix){if(aObjet(s,'barricade'))return{repousses:true};
 if(choix==='donner'){const v=Math.min(s.vivres,MODES[s.mode].don),b=Math.min(s.bois,MODES[s.mode].don-v);s.vivres-=v;s.bois-=b;return{v,b}}
 const c=presents(s).sort((x,y)=>y.coeur-x.coeur).slice(0,PILLARDS.cibles);c.forEach(g=>coeur(g,-Math.min(PILLARDS.coeurs,g.coeur-1)));return{touches:c.map(g=>g.id)}}
/* une sortie par jour. Blessure : un coeur de plus en moins, jamais le dernier */
function explorer(s,id,l){const g=la(s,id),L=LIEUX[l];if(!s.act||s.sorti||tempete(s)||!g||!s.visites[l]||(g.coeur<2&&id!=='sofia'))return 0;
 s.act--;s.sorti=1;s.visites[l]--;const v=entre(s,L.v)+(id==='sofia'&&L.v[1]?2:0),b=entre(s,L.b)+(id==='karim'?2:0),p=entre(s,L.p)+(id==='pablo'?1:0);
 s.vivres+=v;s.bois+=b;s.pieces+=p;const blesse=s.r2()<L.risque&&!aObjet(s,'raquettes');if(id!=='sofia')coeur(g,-1);if(blesse)coeur(g,g.coeur>1?-1:0);
 if(L.soin){const m=presents(s).sort((x,y)=>x.coeur-y.coeur)[0];coeur(m,L.soin)}return{v,b,p,blesse}}
function fabriquer(s,id,piece){const o=OBJETS.find(x=>x.id===id);if(!s.act||s.pieces<o.p)return false;
 if(o.multiple){if(s.calfeutre.includes(piece)||!habitable(s,piece))return false;s.calfeutre.push(piece)}else{if(aObjet(s,id))return false;s.objets.push(id)}
 s.act--;s.pieces-=o.p;return true}
/* démonter rend aussi une pièce de métal à partir du parquet */
function demonterSurvie(s,p){const d=s.demonte[p],n=demonter(s,p);if(n&&d>0)s.pieces++;return n}
if(typeof module!=='undefined')Object.assign(module.exports,{MODES,LIEUX,OBJETS,PILLARDS,nouvelleSurvie,aObjet,tempete,pillards,annonce,matin,affronter,explorer,fabriquer,demonterSurvie});
