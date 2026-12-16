# CDC - L'Immeuble (nom de code)

Version 2, 16/12/2026. **Remplace le premier fichier « CDC - L Immeuble.md ».**

> **Consignes pour l'usine, à lire en premier**
>
> 1. Placer ce projet dans la file **derrière les projets en cours et derrière The Living Archive**. Ne rien interrompre.
> 2. Démarrer ensuite sans redemander de validation. Envoyer un aperçu à Mohamed à chaque ticket terminé.
> 3. Suivre l'ordre des tickets (partie 12). Aucune image définitive avant le ticket 4.
> 4. **Ne rien soumettre à Apple.** L'envoi est fait par Mohamed.
> 5. Les règles chiffrées viennent de l'annexe A. En cas d'écart avec un tableau, **le code fait foi**.

## 1. Le jeu en une minute

**Pitch :** un hiver sans courant, 30 jours, 12 voisins. Démontez votre immeuble pour les garder en vie.

- **But :** garder le plus de voisins possible jusqu'au retour du courant, au jour 30.
- **Moyen :** chauffer, nourrir, protéger, réconforter.
- **Prix à payer :** presque tout le bois vient de l'immeuble. Chaque pièce démontée est perdue pour toujours.
- **Échec :** un voisin sans cœur fait sa valise. Personne ne meurt.

**Public :** joueurs de survie et de gestion qui en ont assez des jeux en ligne remplis d'achats. Tout public, ton grave mais tendre.

**Ce qui le distingue :** dans les autres jeux on part de rien et on construit. Ici on part d'un immeuble plein de vie et on décide quoi sacrifier.

## 2. Ce que le premier prototype a appris

Mohamed a joué au prototype et a compris « il faut chauffer l'immeuble », mais ni le but, ni en quoi c'était de la survie. Deux corrections **obligatoires** :

1. **Le but est visible en permanence.** En haut de l'écran : « Jour 4 sur 30 » et « 12 voisins sur 12 ». Phrase d'ouverture : « Le courant reviendra dans 30 jours. Gardez-les tous jusque-là. »
2. **Une vraie couche survie** s'ajoute au chauffage : sorties en ville, fabrication, tempêtes et pillards. Elle n'est pas dans le prototype, seulement dans ce document et dans le code.

Prototype, pour le principe et la disposition uniquement : https://claude.ai/artifact/HPxa5uV4ufyJHP1mq7s4rr

## 3. Règles non négociables

- Swift et RealityKit. iPhone, iPad 10/11 pouces et iPad 13 pouces, sans débordement.
- 100 % hors ligne, aucune donnée collectée, aucune publicité, aucun minuteur d'attente, aucune monnaie virtuelle.
- Français et anglais dès la V1. Textes dans des fichiers séparés du code.
- Premier vrai choix en moins de 60 secondes. Pas de flèches qui obligent à cliquer.
- Bouton « Accueil » visible sur tous les écrans. Sauvegarde automatique après chaque action.
- Toute action irréversible affiche son coût **avant** d'être confirmée.

## 4. Une journée (3 à 5 minutes)

1. **Matin.** Météo, menace éventuelle, puis un événement un jour sur deux avec deux choix. L'effet est écrit sur chaque bouton.
2. **Journée : 3 actions** au choix parmi :
   - **Démonter** une pièce pour son bois
   - **Sortir** en ville (une fois par jour)
   - **Fabriquer** un objet
   - **Réconforter** un voisin (une fois par jour et par voisin)
3. **Soir.** Placer les voisins, 3 au plus par pièce, et allumer les poêles. La température de chaque pièce change en direct.
4. **Nuit.** L'immeuble s'éteint pièce par pièce, la neige tombe, puis le bilan : qui va mieux, qui va moins bien, qui est parti.

### Découverte progressive, sans tutoriel

| Jour | Ce qui devient possible |
| --- | --- |
| 1 | Démonter, placer les voisins, allumer |
| 2 | Sortir en ville, premier événement |
| 3 | Réconforter |
| 4 | Fabriquer |
| 7 à 9 | Première tempête |
| 12 à 14 | Premiers pillards |

Ce calendrier concerne l'affichage de la **première partie seulement**. Les suivantes ouvrent tout dès le jour 1.

## 5. Les règles chiffrées

### Chaleur

| Élément | Valeur |
| --- | --- |
| Démonter | 5 bois (meubles), 4 (parquet), 4 (portes et volets). Parquet et portes rendent aussi 1 métal |
| Effet sur l'occupant d'origine | Perd 1 cœur à chaque étape |
| Pièce vidée | Inhabitable, refroidit l'étage du dessus |
| Poêle | 4 bois par nuit |
| Chaleur d'un poêle | Pièce +5, étage du dessus +2, pièces voisines +1 |
| Présence | +0,5 par personne dans la pièce |
| Température affichée | 12 + 2 x degrés ressentis |

| Température la nuit | Effet |
| --- | --- |
| 20° et plus | +1 cœur |
| 12 à 19° | Stable |
| 2 à 11° | -1 cœur |
| Moins de 2° | -2 cœurs |

### Faim

La soupe coûte chaque soir 1 vivre pour 3 voisins, plus 2. S'il en manque, tout le monde perd 1 cœur.

### Sorties en ville

Celui qui sort perd 1 cœur, sauf Sofia. Une blessure coûte 1 cœur de plus, jamais le dernier. Un lieu vidé reste vide.

| Lieu | Vivres | Bois | Métal | Risque de blessure | Visites |
| --- | --- | --- | --- | --- | --- |
| Épicerie | 5 à 8 | 0 | 0 à 1 | 15 % | 4 |
| École | 2 à 4 | 3 à 5 | 0 à 1 | 10 % | 3 |
| Quincaillerie | 0 à 1 | 1 à 2 | 3 à 5 | 20 % | 4 |
| Pharmacie | 1 à 2 | 0 | 0 à 1 | 25 % | 2 |
| Chantier | 0 | 6 à 9 | 2 à 3 | 40 % | 3 |
| Parc | 1 à 3 | 0 à 2 | 0 | 5 % | illimité |

La pharmacie rend aussi 2 cœurs au voisin le plus faible.

### Fabrication

Chaque objet coûte 1 action et du métal. On commence avec 2 métal.

| Objet | Métal | Effet |
| --- | --- | --- |
| Filtre à eau | 4 | La soupe coûte un vivre de moins |
| Pièges à pigeons | 5 | Un vivre chaque matin |
| Calfeutrage | 4 | Un degré ressenti de plus dans la pièce choisie. Plusieurs fois, une fois par pièce |
| Raquettes | 5 | Plus aucune blessure en ville, mais sortir coûte toujours un cœur |
| Barricade du hall | 6 | Les pillards repartent les mains vides |
| Radio à manivelle | 4 | Menaces annoncées 4 jours avant au lieu de 1 |

### Menaces

- **Tempêtes :** trois par partie (jours 7 à 9, 17 à 19, 26 à 28). Deux jours chacune : froid renforcé, aucune sortie.
- **Pillards :** deux passages (jours 12 à 14 et 21 à 23). Trois réponses : donner une partie des réserves, refuser (4 voisins perdent jusqu'à 2 cœurs), ou les laisser repartir devant une barricade construite à temps.
- Toute menace est annoncée la veille, 4 jours avant avec la radio.
- **Aucun combat, aucune arme, aucun sang.** Les pillards sont des silhouettes au portail, pas des monstres.

### Trois difficultés

| Mode | Bois et vivres au départ | Cœurs | Hiver | Pillards demandent |
| --- | --- | --- | --- | --- |
| Doux (proposé à la première partie) | 18 et 24 | 5 | Clément | 4 |
| Normal | 12 et 16 | 4 | Rude | 7 |
| Grand froid | 12 et 16 | 4 | Très rude | 7 |

### Les cinq fins

| Fin | Condition au jour 30 |
| --- | --- |
| Le printemps rentre par la porte | 10 voisins ou plus **et** 25 % de l'immeuble intact |
| Tous là, entre quatre murs | 9 voisins ou plus |
| Ceux qui sont restés | 5 à 8 voisins |
| Des murs et quelques voix | 1 à 4 voisins |
| La dernière valise | Plus personne |

### Équilibrage mesuré

2 000 parties simulées par case, avec le code de l'annexe A. Lire : voisins restants, part de l'immeuble intacte.

| Joueur simulé | Doux | Normal | Grand froid |
| --- | --- | --- | --- |
| Au hasard | 0,2 et 58 % | 0,1 et 67 % | 0 et 71 % |
| Distrait | 5,3 et 4 % | 2,1 et 11 % | 0,9 et 20 % |
| Appliqué | 12 et 1 % | 12 et 1 % | 11,8 et 1 % |
| Expert | 12 et 86 % | 12 et 53 % | 11,6 et 33 % |

À savoir : sauver tout le monde est à la portée d'un joueur appliqué. Le vrai défi est de sauver **aussi** l'immeuble. Les robots appliqué et expert jouent sans erreur, un humain sera en dessous. **Seul le ticket 3 dira si c'est amusant.**

## 6. Les 12 voisins

| Nom | Rôle | Pièce d'origine | Talent | Allure |
| --- | --- | --- | --- | --- |
| Odile | Ancienne gardienne | Loge | Remonte le moral de 2 au lieu de 1 | Gilet bleu canard, clés à la ceinture |
| Gaston | Retraité, et son chat Réglisse | Salon du rez-de-chaussée | Le chat tient chaud : 1 degré de plus dans sa pièce | Pull moutarde, barbe blanche, chat sur les genoux |
| Marius | Menuisier | Atelier | Deux bois de plus par démontage | Tablier vert, crayon sur l’oreille |
| Inès | Infirmière | Cabinet | Dans sa pièce, on perd un cœur au plus par nuit | Blouse claire, gros gilet, trousse en cuir |
| Bako | Cuisinier | Cuisine | La soupe coûte un vivre de moins | Veste blanche, toque usée |
| Lila | Violoncelliste | Salle de musique | Sa pièce gagne un cœur un soir sur trois | Robe bordeaux, cheveux roux, violoncelle |
| M. Fournier | Horloger | Horlogerie | Le premier poêle coûte un bois de moins | Costume ardoise, loupe au front |
| Sofia | Livreuse | Studio | Sort sans se fatiguer, rapporte 2 vivres de plus là où il y en a | Coupe-vent orange, vélo cargo |
| Karim | Instituteur | Salle de classe | Rapporte 2 bois de plus quand il sort | Chemise bleue, craie sur les doigts |
| Victor | Propriétaire | Grand appartement | Réserve cachée : 6 bois dès le jour 10 | Manteau noir, trousseau de clés |
| Mme Petrov | Couturière | Salon de couture | Rideaux doublés : 2 degrés de plus dans sa pièce | Châle prune, mètre ruban |
| Pablo | Couvreur | Mansarde | Le dernier étage perd moins de chaleur, rapporte 1 métal de plus quand il sort | Bonnet rouge, cordes et mousquetons |

### Petites histoires, en 3 moments chacune

Elles ne se déclenchent que si le voisin est encore là, et changent une phrase de la fin.

- **Odile :** Elle cache une lettre de l’ancien propriétaire. À la fin, elle la lit au hall réuni.
- **Gaston :** Réglisse disparaît deux jours. On le retrouve, et il n’est pas rentré seul.
- **Marius :** Il doit débiter l’armoire qu’il a faite pour sa femme. Accepter, refuser, ou en garder une porte.
- **Lila :** Son violoncelle est en épicéa sec. Le bois serait parfait, la musique aussi.
- **Sofia :** Elle croise chaque jour une lumière dans un immeuble vide.
- **Victor :** Il avoue sa réserve, puis propose d’ouvrir son appartement à tous.
- **Mme Petrov :** Elle coud un grand rideau avec un morceau de chaque appartement.
- **Karim :** Il tient la classe dans la pièce la plus chaude. Un jour, elle n’est plus chaude.

Animaux : le chat Réglisse dès le départ, et une chienne qui peut arriver par un événement. Ils se déplacent, dorment près des poêles, réagissent au froid.

## 7. Les 12 pièces

| Étage | Pièce | Ce qu'on y voit, et qu'on démonte |
| --- | --- | --- |
| Rez-de-chaussée | Salon du rez-de-chaussée | Canapé en velours, tapis, poste de radio |
| Rez-de-chaussée | Loge | Casier à clés, fauteuil, courrier |
| Rez-de-chaussée | Atelier | Établi, étau, rabots |
| 1er étage | Cabinet | Armoire à pharmacie, divan |
| 1er étage | Cuisine | Fourneau, casseroles de cuivre |
| 1er étage | Salle de musique | Piano, pupitre, violoncelle |
| 2e étage | Horlogerie | Horloge comtoise, établi d’horloger |
| 2e étage | Studio | Vélo cargo, lit mezzanine |
| 2e étage | Salle de classe | Tableau vert, pupitres, cartes |
| 3e étage | Grand appartement | Buffet, pendule dorée, lustre |
| 3e étage | Salon de couture | Machine à coudre, mannequin, tissus |
| 3e étage | Mansarde | Lit sous la pente, cordes, lucarne |

Au premier coup d'œil, on doit deviner qui vit là.

## 8. Écrans

| Écran | Contenu | Point d'attention |
| --- | --- | --- |
| Accueil | L'immeuble la nuit, fenêtres allumées. Continuer, Nouvel hiver, Réglages | L'effet waouh est ici. Les fenêtres montrent l'état de la partie en cours |
| Jeu, jour | Immeuble plein écran, réserves en haut, panneau d'action en bas | Le panneau ne cache jamais la pièce choisie : la vue glisse vers le haut |
| Jeu, soir | Températures par pièce, déplacement par glisser ou par toucher | Bouton « Mêmes poêles qu'hier » |
| Ville | Plan dessiné des 6 lieux, risques et stocks restants | Choisir qui sort, puis où |
| Atelier | 6 objets, coût, effet | Objets fabriqués visibles dans l'immeuble |
| Bilan de nuit | 1 phrase, variations de cœurs | Moins de 5 secondes à lire |
| Fin | Titre, texte, qui est resté, image jour 1 et jour 30 | Image à partager, créée sur l'appareil |
| Réglages | Langue, sons, difficulté, vitesse des animations, achat, restaurer | Restaurer l'achat est exigé par Apple |

Cibles tactiles de 44 points au minimum. Jamais d'information donnée par la couleur seule. VoiceOver sur chaque pièce : nom, occupants, température.

## 9. Direction artistique

**Image cible :** maison de poupée ancienne, coupée en deux, éclairée au feu. Matériaux réels : brique, plâtre, chêne, velours, cuivre, givre.

| Moment | Lumière | Couleurs |
| --- | --- | --- |
| Jour | Blanche, douce, neige | Bleu gris pâle, brique, plâtre crème |
| Soir | Poêles seuls | Bleu pétrole profond, orangé du feu |
| Pièce vidée | Froide, vent | Bleu acier, blanc |
| Tempête | Presque monochrome | Gris bleu, quelques braises |

**Le contraste central :** au jour 1 l'immeuble déborde de vie, au jour 30 il est nu mais le feu brûle encore. Cette image est l'argument de vente.

### Méthode

Tout ce qui ne bouge pas est une image peinte, calée sur la caméra fixe. Seul ce qui bouge est en 3D temps réel.

| Visuel | Quantité |
| --- | --- |
| Façade en coupe, toit, rue : jour, soir, tempête | 3 |
| Pièces en 4 états : meublée, sans meubles, sans parquet, ouverte au vent | 48 |
| Masques de lumière des poêles | 12 |
| Plan de la ville et 6 lieux | 7 |
| Objets fabriqués, posés dans l'immeuble | 6 |
| Voisins en 3D : repos, marche, froid, sommeil, valise | 12 |
| Chat et chienne | 2 |
| Silhouettes des pillards | 3 |
| Effets : flamme, fumée, neige, souffle, poussière, givre | 6 |

**Règles de production**

- Les 4 états d'une pièce partent de la **même image**, retouchée localement. Cadrage ou fenêtre qui bouge : image refusée.
- **Pilote obligatoire :** la salle de musique, 4 états, jour et soir. Les 11 autres pièces attendent sa validation par le contrôle qualité.
- Le style du pilote sert de référence à toutes les pièces, sans dérive de l'une à l'autre.
- Ne rien reprendre de Whodunwick, Nuit des Spectres ou Wattville : ni décor, ni mise en scène.

### Le moment fort : le démontage

Les objets se démontent vraiment, pièce après pièce, pendant 2 secondes environ. Le bois glisse vers la réserve, la poussière retombe, l'écho de la pièce change. Contrôler l'animation **sur toute sa durée** : rien ne traverse un mur, rien ne flotte.

## 10. Son

- Ambiance : feu, vent, craquements, pas à l'étage, cuillères dans les bols.
- Le son suit l'immeuble : plus il est vide, plus il résonne.
- Violoncelle de Lila certains soirs, seulement si elle est là. Son absence doit s'entendre.
- Tempête : vent qui monte dès la veille. Pillards : coups au portail, puis silence.
- Pas de musique de fond continue, pas de voix en V1.

## 11. Garde-fous juridiques

**Deux jeux à ne pas approcher :**

- **Last Beacon: Survival**, à l'origine de l'idée. Interdits : océan, île, phare, plongeur, « Jour 1 » en gros titre sur les captures, barre de ressources semblable.
- **This War of Mine**, le plus proche par la structure (abri vu en coupe, jour et nuit, sorties, pillages). Interdits : guerre, soldats, ruines bombardées, rendu crayonné gris, mort des personnages, vol chez des civils, textes ou lieux semblables.

Ce qui nous éloigne doit rester visible : on démonte au lieu de construire, 12 voisins chaleureux, couleurs de maison de poupée, hiver et non guerre, aucun combat.

**Règles**

- Aucun nom ni capture d'un autre jeu dans les consignes de génération. Vaut aussi pour Frostpunk, Whiteout Survival et Holdfast.
- Aucun nom de concurrent dans les mots-clés.
- Pas de croix rouge à l'image : c'est un emblème protégé. Pour Inès et la pharmacie, utiliser une trousse ou un mortier.
- Archiver consignes, graines et versions datées de chaque visuel.
- Avant l'envoi : comparaison côte à côte avec les captures des deux jeux ci-dessus.

**Nom :** « L'Immeuble » est un nom de code. Écartés car déjà vus : « Last Warm Room », « The Warm Room », « 30 Nights ». Proposer 3 noms contrôlés sur l'App Store, l'INPI, l'EUIPO et les noms de domaine, pensés pour un joueur qui cherche un jeu de survie hors ligne.

## 12. Tickets, dans l'ordre

| N° | Ticket | Terminé quand | Sinon |
| --- | --- | --- | --- |
| 1 | Porter l'annexe A en Swift, avec tests automatiques | La partie témoin (annexe B) donne les mêmes chiffres aux jours 10, 20 et 30 | Corriger avant toute interface |
| 2 | Version grise jouable, **avec** sorties, fabrication et menaces, sur iPhone et iPad | 3 parties de 30 jours sans blocage, reprise après fermeture | Ne pas passer au 3 |
| 3 | Test humain sur TestFlight, Mohamed et 4 proches | Le but est compris sans aide en 1 minute, et 3 sur 5 relancent une partie d'eux-mêmes | **Arrêter et prévenir Mohamed** |
| 4 | Pilote image : salle de musique, 4 états, jour et soir | Cadrage identique, effet waouh, aperçu envoyé | Revoir la méthode |
| 5 | Les 11 autres pièces, façade, ville | Contrôle pièce par pièce, style constant | Refaire la pièce |
| 6 | Voisins, animaux, feu, démontage, tempête | Plausible sur toute la durée | Refaire |
| 7 | 40 événements de plus et 8 histoires, en français et en anglais | Relus, aucun doublon, aucun choix évident | Réécrire |
| 8 | Sons | Pas de boucle audible | Refaire |
| 9 | Nom, icône, achat intégré, fiche App Store | Nom contrôlé, captures tirées du jeu | Bloquer l'envoi |
| 10 | Contrôle final sur appareils réels | Liste de la partie 14 entièrement cochée | Corriger |

Les tickets 7 et 8 peuvent avancer en parallèle du 5 et du 6.

**Réduction possible si le planning dérape :** 6 histoires au lieu de 8, 40 événements au lieu de 60, un seul état de tempête. Ne jamais réduire : les 4 états des pièces, le démontage, la clarté du but.

## 13. Modèle et fiche App Store

- Téléchargement gratuit, jours 1 à 10 jouables. **Achat unique** pour les jours 11 à 30, les 3 difficultés et toutes les fins.
- Prix conseillé : **2,99 €**, modifiable par Mohamed dans App Store Connect. Ne jamais écrire le prix dans le code : l'afficher depuis StoreKit.
- L'écran d'achat arrive après le bilan de la nuit 10, partie conservée, sans compte à rebours.
- Builds de test entièrement débloqués, blocage remis pour la version finale.
- Âge : déclarer peur légère et peu fréquente si le questionnaire le demande.

**Sous-titre (30 caractères max) :** « Survie hors ligne, 30 jours » / « Offline survival, 30 days »

**Début de description, français :** « Plus de courant. Trente jours d'hiver. Douze voisins qui comptent sur vous. Démontez l'immeuble pour nourrir les poêles, fouillez la ville gelée, tenez jusqu'au printemps. Hors ligne, sans publicité, un seul achat. »

**Début de description, anglais :** « No power. Thirty days of winter. Twelve neighbours counting on you. Take the building apart to feed the stoves, search the frozen city, hold on until spring. Offline, no ads, one single purchase. »

**Captures, dans l'ordre :** immeuble plein au premier soir, démontage d'une pièce, ville gelée, tempête, immeuble nu avec un dernier feu. Toutes prises dans le jeu.

## 14. Contrôle final

- [ ] Un inconnu explique le but après 1 minute de jeu
- [ ] Partie témoin identique à l'annexe B
- [ ] 30 jours joués sans blocage en français et en anglais
- [ ] Fermeture brutale à chaque phase : la partie reprend au même point
- [ ] iPhone, iPad 11 et 13 pouces : rien ne déborde, rien ne cache une pièce
- [ ] 60 images par seconde visées, 30 au minimum, sans surchauffe après 30 minutes
- [ ] Mode avion : tout fonctionne, achat déjà fait compris
- [ ] Achat, restauration et refus d'achat testés
- [ ] VoiceOver et taille de texte agrandie
- [ ] Comparaison avec Last Beacon et This War of Mine faite et archivée
- [ ] Captures de la fiche identiques au jeu

## Annexe A. Moteur de référence

JavaScript sans affichage. Contient les voisins, les pièces, 20 événements, les lieux, les objets, les menaces et les 3 difficultés. Une partie du jeu complet se crée avec `nouvelleSurvie(graine, mode)`.

**Ordre d'une journée :** `matin`, puis `affronter` si `pillards` est vrai, puis `choisir` si `evenement` existe, puis les actions, puis déplacements et poêles, puis `nuit`.

**Attention au portage :** `alea` repose sur des entiers 32 bits avec débordement (`Math.imul`, `|0`, `>>>`). En Swift, utiliser `Int32` et `UInt32` avec `&+` et `&*`. Il y a deux tirages séparés : `s.r` pour la base, `s.r2` pour la survie. `sortir` et `demonter` sont les versions de base, le jeu utilise `explorer` et `demonterSurvie`.

```js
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
```

## Annexe B. Partie témoin

Graine 2026, mode normal. Rejouer les actions dans l'ordre et comparer :

| Fin du jour | Bois | Vivres | Métal | Voisins | Immeuble |
| --- | --- | --- | --- | --- | --- |
| 10 | 0 | 9 | 11 | 12 | 58 % |
| 20 | 1 | 9 | 29 | 12 | 22 % |
| 30 | 1 | 2 | 29 | 3 | 22 % |

Fin attendue : `murs`.

Codes : `j` matin, `p` pillards, `e` choix d'événement, `d` démonter, `s` sortir (voisin, lieu), `c` réconforter, `k` fabriquer (objet, pièce), `m` déplacer (voisin, pièce), `f` poêle, `n` nuit.

```json
{"graine":2026,"mode":"normal","actions":[["j"],["s","sofia",2],["k","filtre"],["d",9],["m","odile",4],["m","gaston",4],["m","marius",3],["m","lila",3],["m","karim",7],["m","victor",7],["m","petrov",6],["m","pablo",6],["f",4],["f",3],["f",7],["f",6],["n"],["j"],["e",0],["s","sofia",4],["k","pieges"],["d",9],["f",4],["f",3],["f",7],["f",6],["n"],["j"],["s","sofia",4],["d",9],["d",10],["f",4],["f",3],["f",7],["f",6],["n"],["j"],["e",0],["s","sofia",0],["d",10],["f",4],["f",3],["f",7],["n"],["j"],["k","barricade"],["s","sofia",4],["d",10],["f",4],["f",3],["f",7],["f",6],["n"],["j"],["e",0],["s","sofia",1],["d",11],["c","pablo"],["f",4],["f",3],["f",7],["f",6],["n"],["j"],["s","sofia",1],["d",11],["d",11],["f",4],["f",3],["f",7],["f",6],["n"],["j"],["e",0],["d",0],["d",0],["d",0],["f",4],["f",3],["f",7],["f",6],["n"],["j"],["d",1],["d",1],["c","odile"],["f",4],["f",3],["f",7],["f",6],["n"],["j"],["e",0],["s","sofia",0],["d",1],["f",4],["f",3],["f",7],["f",6],["n"],["j"],["s","sofia",1],["d",2],["d",2],["f",4],["f",3],["f",7],["f",6],["n"],["j"],["p","refuser"],["e",0],["s","sofia",2],["d",2],["f",4],["f",3],["n"],["j"],["s","sofia",2],["d",5],["d",5],["f",4],["f",3],["f",7],["f",6],["n"],["j"],["e",0],["s","sofia",0],["d",5],["c","lila"],["f",4],["f",3],["f",7],["f",6],["n"],["j"],["s","sofia",2],["d",8],["d",8],["f",4],["f",3],["f",7],["f",6],["n"],["j"],["e",0],["s","sofia",5],["d",8],["d",6],["f",4],["f",3],["f",7],["n"],["j"],["s","sofia",5],["d",7],["d",4],["f",4],["f",3],["f",7],["f",6],["n"],["j"],["e",0],["s","sofia",5],["f",4],["n"],["j"],["n"],["j"],["e",0],["n"],["j"],["p","refuser"],["s","sofia",5],["c","odile"],["c","gaston"],["n"],["j"],["e",0],["c","bako"],["c","sofia"],["s","sofia",5],["f",4],["f",3],["n"],["j"],["s","sofia",5],["c","fournier"],["c","sofia"],["f",4],["n"],["j"],["e",0],["s","sofia",5],["c","petrov"],["c","pablo"],["n"],["j"],["s","sofia",5],["c","odile"],["c","gaston"],["n"],["j"],["e",0],["s","sofia",5],["c","ines"],["f",4],["n"],["j"],["c","lila"],["c","fournier"],["c","sofia"],["n"],["j"],["e",0],["c","fournier"],["c","sofia"],["n"],["j"],["c","marius"],["c","fournier"],["c","sofia"],["n"],["j"],["e",1],["c","marius"],["c","ines"],["c","lila"],["n"]]}
```
