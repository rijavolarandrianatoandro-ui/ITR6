# ITR 2006 — Prototype 3D « village & héros » (Godot 4.8, 3D, mobile d'abord)

Prototype jouable en 3D **100 % formes géométriques Godot** (aucun asset externe :
pas de modèle, pas de texture, pas de police importée). Le jeu a été entièrement
refait en 3D : l'ancien jeu 2D (vue de dessus, tir & survie) a été supprimé, seuls
les boutons du menu et les greffons (addons) ont été conservés.

Scène principale : `res://src/ui/main_menu.tscn` (F5). Monde de jeu :
`res://src/world/prototype_3d.tscn`.

---

## 1. Boucle de jeu

```mermaid
flowchart LR
    Menu[Menu: JOUER] --> Plane[Avion au-dessus du village]
    Plane -->|appui à l'écran| Jump[Saut dans le vide]
    Plane -->|auto à 58 % du trajet| Jump
    Jump --> Fall[Chute ~3 s, caméra qui suit]
    Fall --> Land[Atterrissage]
    Land --> God[Vue Dieu: caméra d'ensemble]
    God -->|tap sur le héros| Select[2 boutons: Controler / Jouer]
    Select -->|Controler| Tap[Cercle blanc sous le héros\n+ tap sur la carte = ordre\n+ marqueur 2 s à l'arrivée]
    Select -->|Jouer| Play[Joystick + 4 boutons\ncaméra 3e personne]
    Tap --> Loop
    Play --> Loop{Récolte / Combat / Craft}
    Loop -->|arbre / rocher| Loot[Bois / Pierre]
    Loop -->|adversaire| Xp[XP: récolte, ressource, élimination]
    Xp --> Level[Niveau -> super pouvoir débloqué]
    Loot --> Craft[Lance / Arc / Bouclier]
    Craft --> Loop
    Level --> Loop
```

## 2. Les quatre façons de jouer (`Prototype3DControl.Mode`)

| Mode | Caméra | Pointeur | Ce qui est affiché |
|---|---|---|---|
| `INTRO` | suit l'avion puis la chute | appui = sauter | avion, héros, aide « appuie pour sauter » |
| `GOD` | vue d'ensemble (RTS), glissement = déplacement, molette = zoom | tap sur le héros **seul** (± 72 px) = le sélectionner | statuts, craft, 2 boutons ronds sur le héros |
| `TAP` | identique à `GOD` | tap n'importe où = ordre de déplacement | cercle blanc sous le héros, marqueur 2 s à la destination |
| `PLAY` | 3e personne orbitale derrière le héros | glissement (hors commandes) = rotation, molette = zoom | joystick virtuel + 4 boutons ronds + jauge d'XP |

Une seule `Camera3D` est partagée : `Prototype3DGodCamera` la pilote en `INTRO`/`GOD`/`TAP`
et `Prototype3DCamera` en `PLAY` (`Prototype3D._update_camera`).

**Cadrage à l'atterrissage** : pendant le vol et la chute la caméra reste haut (58 m puis
34 m) pour montrer le village, puis elle **cadre le héros à 26 m** (`LANDING_DISTANCE`),
avec un anneau de repère et le message « TON PERSONNAGE ». Sans ce recadrage le héros
restait à 44 m et mesurait quelques pixels : impossible à voir et à toucher, le jeu
semblait bloqué.

**Entrées** : tout est écouté dans `Prototype3D._input`, donc **avant** l'interface — un
contrôle qui recouvrirait l'écran ne peut plus avaler un appui destiné au jeu. En échange,
`Prototype3DHud.blocks_pointer()` réserve les zones de l'interface (il parcourt les
contrôles qui prennent la souris, panneau et boutons compris) : un appui sur un bouton ne
fait donc ni bouger le héros ni tourner la caméra.

Tap contre glissement : seul le **mouvement** décide (`TAP_SLOP = 18 px`). Un appui long
sans bouger reste donc un « tap », ce qui est indispensable au doigt comme au test.
L'appui sur le héros est reconnu dans un rayon de **84 px** autour de lui.

**Clavier (bonus PC)** : Entrée/Espace saute depuis l'avion, puis Entrée (ou F) choisit le
héros ; `1` = « Controler », `2` (ou Entrée) = « Jouer » ; Échap revient à la vue
d'ensemble avec le héros toujours choisi. Clic droit = rotation de la caméra, molette =
zoom, WASD/flèches = déplacement.

## 3. Commandes tactiles du mode « Jouer »

`Prototype3DPlayUi` construit tout en code, dans l'esprit de la référence fournie
(cercles translucides, symbole au centre, dispositions en éventail) :

| Commande | Ce qu'elle fait | Câblage |
|---|---|---|
| Joystick (quart bas-gauche) | déplacement du héros | greffon `virtual_joystick_DX`, mappé sur les actions `move_left/right/up/down` ; la zone qui le saisit est large (2,9 × son rayon) pour le doigt |
| **A** (bouton 1) | action contextuelle **et** confirmation | `player.do_action()` → `Prototype3DCombat.do_action()` |
| **2** | attaque selon l'arme (poings / lance / arc) | `player.attack()` |
| **3** | capacité de l'avatar (fureur / ruée / tourelle) | `player.cast_ability(0)` |
| **4** | **super pouvoir**, verrouillé tant que le niveau requis n'est pas atteint | `player.cast_super()` |

Le clavier reste utilisable sur PC (WASD/flèches, Espace = attaque, E = action, Q/R = capacités).
Les zones du joystick et des boutons bloquent la rotation de caméra (`Prototype3D.blocks_pointer`).
Appuyer sur **4** verrouillé affiche la condition (« Super pouvoir : niveau 4 requis »).

## 4. Progression et super pouvoir

`PlayerProgress` (niveau 1 à 12) : palier = `60 + 20 × (niveau − 1)` XP.
Gains : récolte (+2 par coup), ressource détruite (+8), adversaire éliminé (+30).

`SuperAbility` (bouton 4) : niveau **4** requis, recharge **45 s**. Une variante par clan,
plus forte que la capacité de l'avatar :

| Clan | Super | Effet |
|---|---|---|
| Guerrier | **SÉISME** | ondée de choc : 46 dégâts à 7,5 m alentour + fureur 6 s |
| Éclaireur | **OURAGAN** | 8 flèches en cercle (30 dégâts, portée 26 m) |
| Ingénieur | **FORTERESSE** | 3 tourelles en triangle + 1 rempart |

## 5. Clans (statistiques identiques au jeu, vitesses converties en m/s par `speed / 45`)

| Clan | Couleur | PV | Vitesse | Mêlée | Récolte | Portée | Craft | Capacité (bouton 3) |
|---|---|---|---|---|---|---|---|---|
| **Guerrier** | rouge | 160 | 4,2 m/s | 26 | 22 | ×1,00 | ×1,0 | **FUREUR** 6 s : mêlée ×1,6, vitesse ×1,2 (20 s) |
| **Éclaireur** | vert | 110 | 5,8 m/s | 16 | 26 | ×1,45 | ×1,0 | **RUÉE** : bond 24 m/s pendant 0,2 s (4 s) |
| **Ingénieur** | bleu | 130 | 4,6 m/s | 18 | 34 | ×1,15 | **×0,7** | **TOURELLE** (22 s), variante **MUR** (8 s) |

Armes (`Crafting.WEAPON_STATS`) : Poings (mêlée, 0 dégât), Lance (14, portée 66), Arc
(24, projectile 620 → 7,75 m/s, portée 520). Recettes : Lance 20 bois, Arc 30 bois +
10 pierre, Bouclier 15 bois + 30 pierre (+40 PV).

## 6. Carte et peuplement

- `Prototype3DBuilder` : grille **40 × 40** de tuiles de **2 m** (80 × 80 m), place centrale
  (`PLAZA_HALF 4`), routes en croix (`ROAD_HALF 1`), 4 couleurs de tuile rendues par un
  **MultiMesh par couleur** (4 appels de dessin), sol unique en `StaticBody3D`.
- `Prototype3DVillage` : 16 maisons (toit à deux pans, porte, fenêtres, cheminée) aux
  tuiles `HOUSE_TILES = [12, 15, 25, 28]`, puits, lampes, caisses, 8 barrières percées
  aux routes ; chaque bâtiment bloque sa tuile (`blocker`) pour que personne ne le traverse.
- `Prototype3DPopulation` : 620 ressources (arbres et rochers) semées hors du bâti,
  indexées dans des **cases de 12 m** (`_buckets`) pour que « la ressource la plus proche »
  ne balaie plus les 620 nœuds ; 14 bots répartis en 4 camps aux coins.

## 7. Fichiers (une responsabilité par fichier)

| Dossier | Fichier | Rôle |
|---|---|---|
| `core/` | `clan_data.gd`, `crafting.gd`, `game_state.gd`, `sfx*.gd` | données de clans, recettes, état partagé, sons synthétisés |
| `core/` | `network_manager.gd`, `net_hub.gd`, `enet_backend.gd`, `gdsync_backend.gd`, `peer_registry.gd` | mise en réseau (conservée, non branchée au monde 3D) |
| `player/` | `prototype_3d_actor.gd` | corps commun joueur/bot : vie, déplacement, ordres, XP, super |
| `player/` | `prototype_3d_actor_input.gd` | entrées clavier du héros (bonus PC) |
| `player/` | `prototype_3d_bot.gd` | IA : cible, récolte, errance (pense toutes les 0,35 s) |
| `player/` | `prototype_3d_combat.gd` | attaque, récolte, craft, capacités, butin |
| `player/` | `prototype_3d_drop.gd`, `prototype_3d_camera.gd` | chute parachutée, caméra 3e personne orbitale |
| `player/` | `player_ability.gd`, `player_progress.gd`, `super_ability.gd` | capacités d'avatar, niveaux/XP, supers |
| `weapons/` | `prototype_3d_projectile.gd` | flèche (`Area3D`) avec impact |
| `world/` | `prototype_3d.gd` | chef d'orchestre : modes, caméras, entrées, fin de partie |
| `world/` | `prototype_3d_intro.gd`, `prototype_3d_plane.gd` | avion, proposition de saut, largage forcé |
| `world/` | `prototype_3d_god_camera.gd`, `prototype_3d_marker.gd` | caméra d'ensemble, cercle blanc du héros et marqueur 2 s |
| `world/` | `prototype_3d_control.gd` | modes, sélection du héros seul, tap → ordre |
| `world/` | `prototype_3d_builder.gd`, `prototype_3d_village.gd`, `prototype_3d_shapes.gd` | terrain, village, fabrique de formes |
| `world/` | `prototype_3d_population.gd`, `prototype_3d_resource.gd`, `prototype_3d_deployable.gd`, `prototype_3d_effects.gd` | ressources et index spatial, récolte, tourelles/murs, effets |
| `ui/` | `main_menu.*`, `menu_multi.gd`, `clan_preview.gd`, `menu_click_fallback.gd` | menu conservé (un seul bouton JOUER + hôte/rejoindre) ; les clics du menu sont traités avant l'interface (`MenuClickFallback`) : ils marchent même si un contrôle recouvre l'écran ou si la fenêtre de jeu réintégrée à l'éditeur ne les reçoit pas. Entrée ou Espace lance la partie. |
| `ui/` | `prototype_3d_hud.gd`, `prototype_3d_play_ui.gd`, `prototype_3d_selection_ui.gd`, `prototype_3d_round_button.gd` | HUD, joystick + 4 boutons, boutons Controler/Jouer, bouton rond réutilisable |

## 8. Tests

`res://tests/` (17 tests, tous verts via `run_tests`) :

- `test_gameplay_flow.gd` — saut → atterrissage → vue Dieu, héros sur une case libre,
  tap sur le héros seul, boutons Controler/Jouer, ordre de déplacement + marqueur,
  glissement qui fait tourner la caméra en `PLAY`.
- `test_third_person.gd` — cadrage 3e personne derrière le héros, rotation, zoom,
  déplacement relatif à la caméra, attaque, HUD.
- `test_play_ui.gd` — paquet tactile visible seulement en `PLAY`, blocage du pointeur,
  joystick → actions `move_*` → déplacement réel du héros, les 4 boutons agissent,
  XP/niveau, verrouillage et déclenchement du super, salve de l'Éclaireur.
- `test_vraiment_jouable.gd` — le jeu répond : cadrage du héros à l'atterrissage, appuis
  souris qui parviennent jusqu'à la logique (sélection, ordre, marqueur), glissement qui
  tourne la caméra, zones réservées par l'interface (et pas ailleurs), parcours complet au
  clavier, et préparation de partie par le menu.

Deux pièges appris et documentés dans les tests : chaque monde doit être retiré de
l'arbre (`remove_child` + `queue_free`) avant le suivant, et il faut laisser passer une
douzaine de pas de physique après la construction de la carte (le moteur rattrape l'à-coup).

## 9. Décisions et limites connues

- **Mobile d'abord** : commandes tactiles complètes, HUD lisible au doigt, joystick large ;
  le clavier et la souris restent utilisables sur PC.
- **Addons conservés** (GD-Sync, PhantomCamera, virtual_joystick_DX, sky_3d, terrain_3d,
  activeFrameHitbox) ; `res://demo` et le pack de sons n'ont pas été touchés.
- **Multijoueur non rebranché** : le code réseau est conservé, mais hôte/rejoindre chargent
  la scène 3D en solo (un message le dit dans le menu). Le bouton JOUER lance donc toujours
  une partie solo, y compris quand le mode multijoueur est sélectionné.
- **Boutons du menu** : ils répondent au clic même sous un contrôle qui recouvre tout
  l'écran, parce que `MainMenu._input` traite l'appui avant l'interface et consomme
  l'évènement (donc jamais deux actions pour un clic). Si la fenêtre de jeu ne reçoit
  aucun clic — cas connu de la réintégration du jeu dans l'éditeur —, on peut aussi
  lancer la partie avec Entrée ou Espace, et tout le jeu au clavier ensuite.
- `R` est à la fois `restart_match` et `ability_alt` ; la touche relance la partie.
- **Performance** : en éditeur (GTX 950M, gl_compatibility, vsync) environ 50 FPS en `PLAY`.
  Le script n'est plus le facteur limitant (l'IA des bots ne balaie plus les 620 ressources,
  et les maillages/matériaux sont partagés) ; le rendu CPU reste le poste principal à cause
  des ~1 200 petits maillages du décor. Prochaine étape pour mobile : rendre les arbres et
  rochers en `MultiMeshInstance3D` (2 appels de dessin) ou réduire `RESOURCE_COUNT`.
- Dans l'environnement de test automatisé de l'éditeur, les évènements d'entrée injectés
  n'atteignent pas la scène du jeu : les commandes tactiles sont donc vérifiées en appelant
  les gestionnaires et par capture d'écran du jeu lancé, pas par frappe simulée.
