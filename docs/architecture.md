# ITR 2006 — Prototype « Tir & Survie » (Godot 4.8, 2D vue de dessus)

Prototype jouable d'un jeu de tir/survie top-down **100 % formes géométriques** :
aucun asset externe (pas de sprites, pas de polices, pas de sons importés).

Scène principale : `res://src/ui/main_menu.tscn` (F5 dans l'éditeur). Prototype 3D isolé : `res://src/world/prototype_3d.tscn` (ouvrir puis lancer pour l'essayer ; WASD/flèches pour bouger).

---

## 1. Règles du projet et état de conformité

| Règle | État |
|---|---|
| 1. Aucun fichier brouillon, aucun fichier à la racine (`test*`, `temp*`) | ✅ respecté (doc déplacée dans `docs/`) |
| 2. Architecture `res://src/` : `core/`, `player/`, `weapons/`, `world/`, `ui/` | ✅ respecté |
| 3. Scripts < 150 lignes, une responsabilité, typage strict, commentaires FR | ✅ respecté : 67 scripts, 84 lignes en moyenne, le plus long fait 149 lignes |
| 4. Brique par brique | ✅ chaque brique est livrée et expliquée séparément |
| 5. DA épurée, formes douces, ombres légères, Glow via `WorldEnvironment` | ✅ respecté : lueur douce, ombres portées, carte lissée (filtre LINEAR), traits antialiasés |

---

## 2. Boucle de jeu

```mermaid
flowchart LR
    Menu[Menu principal] -->|Solo / Hôte / Rejoindre| World[World]
    World --> Map[Génération carte 150x150]
    Map --> Drop[Largage: avion]
    Drop -->|ACTION| Fall[Chute 3 s: le perso rétrécit]
    Fall --> Land[Atterrissage]
    Land --> Loop{Récolte / Combat}
    Loop -->|Arbre| Wood[Bois]
    Loop -->|Rocher| Stone[Pierre]
    Wood --> Craft[Craft: Lance / Arc / Bouclier]
    Stone --> Craft
    Craft --> Loop
    Loop -->|Bots éliminés| Score[Éliminations]
```

### Clans

| Clan | Forme / couleur | PV | Vitesse | Mêlée | Récolte | Portée | Craft | Capacité (`Q`) |
|---|---|---|---|---|---|---|---|---|
| **Guerrier** | carré rouge | 160 | 190 | 26 | 22 | ×1.00 | ×1.0 | **FUREUR** : 6 s de mêlée ×1,6 et de vitesse ×1,2 (recharge 20 s) |
| **Éclaireur** | triangle vert | 110 | 260 | 16 | 26 | ×1.45 | ×1.0 | **DASH** : bond de 300 px en 0,2 s (recharge 4 s) + **vision large** (caméra ×0,82) |
| **Ingénieur** | hexagone bleu | 130 | 205 | 18 | 34 | ×1.15 | **×0.7 (-30 %)** | **TOURELLE** (recharge 22 s) et **MUR** (`R`, recharge 8 s) |

### Système de contre (mêlée / distance)

- La mêlée frappe **d'autant plus fort qu'elle est proche** : ×1,55 à bout portant, ×1,0 au
  bout de la portée (mains nues 61 px, lance 81 px). Un guerrier qui colle fait donc très
  mal ; un archer doit garder ses distances.
- L'arc ne dépend pas de la distance mais demande **0,65 s par tir** et la flèche vole :
  impossible d'arrêter un assaillant collé à soi. C'est le contre naturel du tir à distance.
- Les capacités complètent le contre : le **DASH** ferme la distance, la **TOURELLE** et le
  **MUR** tiennent une zone et bloquent aussi les flèches.

### Biomes (couleur = vitesse du joueur)

| Biome | Couleur | Vitesse |
|---|---|---|
| Eau | bleu profond | ×0.45 (ralentit) |
| Sable | beige | ×0.95 |
| Herbe | vert | ×1.00 |
| Roche | gris | ×0.70 |

### Ressources et craft

| Ressource | Forme | PV | Butin | Coups pour la casser |
|---|---|---|---|---|
| Arbre | carré vert foncé + tronc | 45 | 6 bois | 2 (Éclaireur/Ingénieur) à 3 (Guerrier) |
| Rocher | carré gris + éclat clair | 70 | 5 pierre | 3 (Éclaireur/Ingénieur) à 4 (Guerrier) |

| Recette | Coût (Guerrier / Éclaireur) | Coût (Ingénieur) | Effet |
|---|---|---|---|
| Lance en bois | 20 bois | 14 bois | mêlée rapide (portée 66) |
| Arc primitif | 30 bois + 10 pierre | 21 + 7 | projectile (24 dégâts, 620 px/s) |
| Bouclier d'écorce | 15 bois + 30 pierre | 10 + 21 | bouclier visuel, +40 PV max |

---

## 3. Contrôles

| Action | Tactile (HUD) | Clavier / souris |
|---|---|---|
| Déplacement | stick virtuel gauche (moitié basse-gauche) | `WASD` / flèches |
| Visée | **stick virtuel droit** (moitié basse-droite) ou souris | souris (dès qu'elle bouge) |
| Tirer / Attaquer | bouton **TIR** ou stick droit maintenu | `Espace` maintenu (tir automatique) |
| Action (sauter, récolter, craft) | bouton **ACTION** — maintenu : récolte en continu | `E` (maintenu : récolte en continu) |
| Craft rapide | barre d'icônes en haut à droite (un appui fabrique) | `C` : panneau détaillé |
| Capacité de clan | bouton **FUREUR / DASH / TOURELLE** (et **MUR**) en haut à droite | `Q` (et `R` pour l'Ingénieur) |
| Annuler | bouton **ANNULER** | `Échap` |
| Craft rapide | bouton **CRAFT** | `C` |
| Zoom caméra | boutons **+ / −** | molette |
| Rejouer / Menu | écran de mort | `R` / `Retour arrière` |

### Réactivité, visée et game feel

- **Craft en un clic** (`HudCraftBar` + `CraftIcons`) : trois icônes géométriques toujours
  à l'écran (lance, arc, bouclier) avec leur coût ; elles s'allument dès que les
  ressources suffisent, cernent l'équipement porté, et **un appui fabrique immédiatement**
  sans ouvrir de panneau. ACTION ne coupe donc plus le jeu (il ne sert qu'à récolter /
  sauter) ; le panneau détaillé reste accessible par le bouton **CRAFT** ou `C`.

- **Priorité de visée** (`PlayerAim`) : stick droit tactile, sinon souris (dès qu'elle
  bouge à l'écran, jamais sur écran tactile), sinon direction de déplacement. Le
  personnage n'a donc plus besoin de bouger pour viser.
- **Aide à la visée** : au tir au doigt ou au bouton, l'ennemi le plus proche dans un
  cône de ±54° et à moins de 340 px est accroché automatiquement (`assisted`).
  Jamais appliquée à la souris, pour ne pas contrarier un joueur précis.
- **Tir et récolte maintenus** : `Espace`/`TIR` et `E`/`ACTION` restent actifs tant que
  le bouton est pressé ; le rythme est donné par les temps de recharge (lance 0,28 s,
  arcs 0,65 s, récolte 0,35 s).
- **Son sec à l'impact** (`Sfx` + `SfxSynth`) : quatre bruits **synthétisés au démarrage**
  (aucun fichier audio) — coup de hache dans le bois, choc sur la pierre, impact sur une
  chair, tir d'arc. Attaque immédiate puis décroissance en 30 à 80 ms, léger écart de
  hauteur à chaque coup (±7 %) pour que deux coups ne sonnent jamais identiques. Les sons
  ne concernent que le **joueur local** : six bots qui récoltent ne font pas un concert.

### Lisibilité et zone qui se resserre

- **Qui est qui** (`PlayerMarker`) : pastille au-dessus de la tête — **verte** pour soi-même,
  **rouge** pour tout le reste — et étiquette de nom teintée de la même façon.
- **Quelle arme** (`PlayerWeaponVisual`) : silhouette et couleur distinctes par arme, donc
  une lance (brun, longue), un arc (jaune, courbé) ou des poings se lisent d'un coup d'œil,
  y compris sur un adversaire. Barre de vie et bouclier sont visibles pour tous.
- **Zone qui se resserre** (`WorldZone`) : anneau rouge de 3200 px de rayon, centré sur un
  point tiré du seed de partie. Après **60 s de grâce**, il rétrécit en 210 s jusqu'à
  420 px. Rester dehors coûte **8 PV par seconde** (flash, texte flottant et secousse
  d'écran comme un vrai coup). Les bots prennent aussi les dégâts et **repartent vers le
  centre** quand ils sont dehors : ils ne meurent plus bêtement à l'extérieur.
- **Bandeau** (`HudZone`) : « ZONE — 4:22 » en clair, puis **« HORS ZONE ! » en rouge** dès
  que le joueur sort. Durée totale d'une partie : ~4 min 30 de resserrement, soit la cible
  de 3 à 7 minutes.

### Bots et durée d'une partie

- **Places toujours comblées** (`BotSpawn`) : en solo l'effectif suit le réglage du menu
  (5 à 10) ; en multijoueur les bots remplissent les places libres jusqu'à **8 combattants**
  (côté hôte/serveur, avec réplication par le `MultiplayerSpawner` en ENet et par
  `multiplayer_instantiate` en GD-Sync). Une partie démarre donc sans temps d'attente.
- **Protection au largage** : 6 s sans pouvoir être blessé après l'atterrissage, signalées
  par un **contour cyan épais** et le message « Protégé 6 s ». Pendant ce temps les bots
  **ne prennent pas le joueur pour cible** : il a le temps de ramasser de quoi crafter.
- **Victoire** (`WorldResult`) : dès que le joueur local est le dernier survivant, l'écran
  de fin s'affiche en vert « **VICTOIRE !** » avec les éliminations et les ressources.
  Le contrôle ne se déclenche jamais dans les 40 premières secondes (le temps que les
  pairs et les bots arrivent).
- **Durée bornée** : la zone se referme en ~4 min 30, ce qui élimine les traînards et
  ramène les parties dans la cible de 3 à 7 minutes.

### Vue oblique « 45° » et personnage

- **Vue** (`Oblique`) : le monde est vu d'un peu plus haut, comme dans *Polytopia*. C'est un
  **projection isométrique 2D** : la caméra tourne de 45° et écrase l'axe vertical à ×0,72 (cos 45°). : tout ce qui est
  couché au sol devient naturellement une ellipse (anneaux de zone, ombres, murs) sans
  toucher à la physique, aux collisions ni au réseau, qui restent en coordonnées « plates ».
- **Éléments verticaux redressés** : le corps du personnage, les arbres, les rochers, les
  tourelles, les étiquettes et les textes flottants appellent `Oblique.upright()`, qui
  annule l'écrasement pour eux seuls (échelle 1 / 0,72 en Y).
- **Personnage** : corps **blanc translucide** (alpha 0,85) — un léger rose pour les
  ennemis — redressé, sans rotation : c'est le **repère de visée** (`Rig`) qui tourne, avec
  l'arme, le viseur et **deux mains flottantes**. La couleur du clan passe dans le halo
  (`SoftGlow`, mélange additif), les mains, l'arme et la traînée.
- **Animations procédurales** (`PlayerAnim`) : **respiration** au repos (échelle ±1,8 %),
  **inclinaison** quand il accélère (rotation jusqu'à 0,1 rad + décalage de 4 px dans la
  direction du mouvement) et **recul** élastique quand il frappe ou qu'il encaisse.
- **Traînée** (`PlayerTrail`) : `Line2D` de 14 points échantillonnés toutes les 35 ms, avec
  un dégradé qui s'efface vers l'arrière ; à l'arrêt elle se résorbe dans le personnage.
- **Ombres** : disque noir flou (`SoftShadow`, alpha 0,40 au centre → 0 au bord) sous le
  joueur, chaque arbre et chaque rocher ; l'ombre reste **couchée au sol**, donc la vue
  oblique l'écrase en ellipse.
- **Glow** (`WorldEnvironment`, mode Canvas) : intensité 0,80, bloom 0,18, seuil 0,60 et
  un niveau de flou large — les armes, les projectiles, le halo du personnage et le flash
  d'impact (modulate > 1) rayonnent.

---

## 4. Architecture `res://src/`

```
src/
├── core/     données partagées, autoloads, réseau
│   ├── clan_data.gd        stats / couleurs / formes des 3 clans
│   ├── crafting.gd         recettes, coûts, statistiques d'armes
│   ├── layers.gd           couches de collision, groupes, biomes
│   ├── game_state.gd       autoload : mode, clan, seed, paramètres réseau
│   ├── network_manager.gd  autoload : façade réseau (API + RPC)
│   ├── net_hub.gd          état réseau partagé et signaux du hub
│   ├── enet_backend.gd     transport ENet (hôte / rejoindre par IP)
│   ├── gdsync_backend.gd   transport GD-Sync (lobby local de l'addon)
│   ├── peer_registry.gd    table pair -> clan
│   ├── sfx.gd              autoload : joue les bruits secs (pool de lecteurs)
│   ├── sfx_synth.gd        synthèse des 4 échantillons, aucun fichier audio
│   ├── oblique.gd          vue oblique 45° : écrasement, redressement, zoom
│   ├── soft_shadow.gd      ombre douce (dégradé radial) pour toutes les entités
│   └── soft_glow.gd        halo lumineux additif, coloré par le clan
├── player/   héros découpé en composants à responsabilité unique
│   ├── player.gd / .tscn   façade : état, boucle, API publique, signaux
│   ├── player_stats.gd     application du bloc de statistiques du clan
│   ├── player_health.gd    PV, bouclier, mort
│   ├── player_inventory.gd bois, pierre, craft, arme équipée
│   ├── player_visuals.gd   façade graphique : corps blanc, halo, arme, traînée
│   ├── player_body_visual.gd  polygone du clan, contour, viseur, anneau de bouclier
│   ├── player_anim.gd      animations procédurales (respiration, inclinaison, recul)
│   ├── player_hands.gd     deux mains flottantes qui tiennent l'arme
│   ├── player_trail.gd     traînée de mouvement qui s'efface
│   ├── player_health_bar.gd  barre de vie et jauge de bouclier
│   ├── player_weapon_visual.gd  silhouette de l'arme tenue (lance / arc / poings)
│   ├── player_marker.gd    pastille d'équipe (vert = soi, rouge = ennemi)
│   ├── player_aim.gd       priorité de visée (stick, souris, déplacement) + aide
│   ├── player_input.gd     entrées du joueur (déplacement, tir, action, capacité)
│   ├── player_ability.gd   capacité du clan : FUREUR, DASH, TOURELLE, MUR
│   ├── bot_ability.gd      choix du moment où un bot déclenche sa capacité
│   ├── player_combat.gd    attaques mêlée/distance et récolte
│   ├── player_drop.gd      avion, chute de 3 s, atterrissage
│   ├── player_network.gd   autorité locale et réplication (ENet / GD-Sync)
│   ├── player_world.gd     passerelles statiques vers la scène World
│   ├── bot.gd / .tscn      bot IA (hérite de Player)
│   └── bot_targeting.gd    choix des cibles du bot
├── weapons/
│   └── projectile.gd / .tscn   flèches et tirs (Area2D + Polygon2D/Line2D)
├── world/
│   ├── world.gd / .tscn        façade : câblage de scène, RPC, API des entités
│   ├── world_factory.gd        instancie et configure chaque type d'entité
│   ├── world_spawner.gd        ressources, bots, avion, joueurs, cible de récolte
│   ├── world_net.gd            backend (solo/ENet/GD-Sync), tirs, pairs distants
│   ├── world_effects.gd        cercles d'impact et textes flottants
│   ├── world_controls.gd       caméra, zoom, entrées globales, redémarrage
│   ├── world_zone.gd           zone qui se resserre : anneau, dégâts, compte à rebours
│   ├── world_result.gd         fin de partie : victoire du dernier survivant
│   ├── bot_spawn.gd            effectif des bots et création selon le backend réseau
│   ├── deployable.gd           tourelle qui tire seule et mur qui bloque le passage
│   ├── world_map.gd            carte 150x150, biomes, requêtes de terrain
│   ├── map_grid.gd             grille de traits par-dessus la texture
│   ├── map_scatter.gd          tirages déterministes (spawns, trajet d'avion)
│   ├── interactable_resource.gd / .tscn   arbres et rochers destructibles
│   ├── resource_visuals.gd     polygones, barre de vie, flash de la ressource
│   └── drop_plane.gd / .tscn   avion de largage
└── ui/
    ├── main_menu.gd / .tscn    mode, clans, bots, hôte/rejoindre
    ├── menu_multi.gd           panneau multijoueur (backend, hôte, rejoindre)
    ├── clan_preview.gd         aperçu du clan choisi (forme, stats, description)
    ├── hud.gd / .tscn          joystick, boutons, écran de mort, câblage
    ├── hud_stats.gd            panneau de statistiques (PV, ressources, arme)
    ├── hud_prompts.gd          messages contextuels (statut, bouton ACTION, aide)
    ├── hud_sticks.gd           joysticks tactiles (déplacement à gauche, visée à droite)
    ├── hud_craft_bar.gd        barre de craft en un clic (état des icônes)
    ├── craft_bar_info.gd       coût affiché et état « déjà équipé »
    ├── craft_icons.gd          pictogrammes géométriques lance / arc / bouclier
    ├── hud_zone.gd             bandeau de zone (compte à rebours, alerte hors zone)
    ├── hud_buttons.gd          câblage des boutons (attaque, action, capacité, zoom)
    ├── hud_ability.gd          boutons de capacité du clan (état et recharge)
    └── craft_menu.gd / .tscn   panneau de craft détaillé
```

### Génération de la carte

Une tuile = 1 pixel d'une `ImageTexture` 150 × 150 affichée par un `Sprite2D`
(`scale = 32` → 4800 × 4800 px), grille dessinée par 302 `Line2D`. Deux
`FastNoiseLite` (seed de partie) : même seed ⇒ carte, ressources et trajet
d'avion identiques sur tous les pairs.

### Direction artistique

Aucun asset externe : uniquement des formes géométriques (`Polygon2D`, `Line2D`,
`ColorRect`), dans un style vectoriel épuré.

- **Lueur** : `WorldEnvironment` (`World/WorldEnvironment`) avec un `Environment`
  en fond *Canvas* (mode 3, obligatoire pour la 2D) et `glow_enabled`, intensité
  `0.55`, seuil HDR `0.72`, bloom `0.1`. Réglages à ajuster dans `world.tscn`.
  La 2D basse dynamique exige un seuil sous 1.0 ; le HUD étant un `CanvasLayer`,
  il ne brille pas.
- **Ombres portées douces** : un `Polygon2D` « Shadow » (noir alpha 0.16, décalé
  de quelques pixels, `z_index = -1`) dans `player.tscn`, `interactable_resource.tscn`
  et `drop_plane.tscn` ; `PlayerVisuals` / `ResourceVisuals` recopient le polygone
  du corps pour que l'ombre suive la forme du clan ou du biome de la ressource.
- **Formes lissées** : la carte est filtrée en `TEXTURE_FILTER_LINEAR` (plus de
  gros pixels nets : les biomes se fondent), la grille est très discrète
  (alpha 0.07) et antialiasée, et tous les `Line2D` de jeu (contours, arme,
  bouclier, traînée de projectile, anneaux d'impact) sont en `antialiased = true`.
- **Interface** : boutons arrondis (`StyleBoxFlat` avec `corner_radius`), panneaux
  translucides, joystick virtuel de l'addon *Virtual Joystick DX*.

---

## 5. Multijoueur

1. **ENet (IP directe)** : l'hôte ouvre `ENetMultiplayerPeer.create_server(27015)`,
   les joueurs/avions/projectiles sont créés par un **`MultiplayerSpawner`**
   (`World/EntitySpawner`, `spawn_path = ../Entities`) piloté par une
   `spawn_function` unique ; chaque personnage est répliqué par un
   **`MultiplayerSynchronizer`** (`position`, `Visual:rotation`, `state`,
   `health`, `weapon`, 20 Hz) avec autorité sur son propre `peer_id` ; les tirs
   passent par l'RPC `receive_projectile`, les ressources détruites par
   `resource_destroyed_remote(net_id)`.
2. **GD-Sync (addon installé, mode local, sans compte ni clé)** :
   `start_local_multiplayer()` + `lobby_create` / `lobby_join` sur le LAN,
   `GDSync.multiplayer_instantiate()` pour le spawn et une variable exposée
   `net_state` pour l'état.

> GD-Sync possède son propre protocole : `MultiplayerSpawner` et
> `MultiplayerSynchronizer` ne fonctionnent qu'avec le backend ENet natif.

Deux instances sur une machine : la première clique *Multijoueur* → **HÉBERGER**,
la seconde *Multijoueur* → **REJOINDRE** avec `127.0.0.1` et le même port.

Dans les deux cas, l'hôte complète l'effectif avec des bots (jusqu'à 8 combattants) pour
que la partie démarre sans attendre : ils passent par le `MultiplayerSpawner` en ENet et
par `multiplayer_instantiate` en GD-Sync.

---

## 6. Vérifications effectuées

- Chargement headless de toutes les ressources `src/` (scripts + scènes) : 0 échec.
- Partie lancée en direct après chaque brique de découpage : menu → monde en **Solo**,
  en **Hôte ENet** et en **GD-Sync local** ; embarquement dans l'avion, saut avec ACTION,
  chute de 3 s, atterrissage, déplacement clavier, zoom, récolte (arbre 60 → 48 PV),
  ouverture/fermeture du panneau de craft, écran de mort après élimination par un bot.
- Sondes headless (GDScript exécuté dans un processus Godot) : transitions d'état du
  joueur chronométrées (avion → chute → sol), `host_enet`/`host_gdsync`/`close`, table des
  pairs, atterrissage en mode hôte, et lecture des libellés du HUD après récolte et craft.
- Brique « réactivité et game feel » : stick droit → visée `(0,-1)` puis 5 tirs en 1,4 s
  avec la lance ; arbre 45 PV cassé en 2 coups (+6 bois), rocher 70 PV en 3 coups
  (+5 pierre) ; aide à la visée qui accroche un bot à 38° (`assisted = true`) et ne
  l'accroche pas quand il est derrière (`false`) ; secousse d'écran à 0,17 px pendant
  l'impact puis 0,00 px après 1,4 s.
- Brique « craft en un clic » : barre à 3 emplacements placée à (942, 66) sur un écran
  1152x648, coûts affichés selon le clan (`14`, `21+7`, `10+21` en Ingénieur), icônes
  éteintes sans ressource puis allumées après +40 bois / +15 pierre (le bouclier reste
  éteint, il manque 6 pierre), fabrication immédiate de la lance puis de l'arc avec le
  bon débit de ressources, et ACTION qui n'ouvre plus le panneau.
- Brique « lisibilité et zone » : anneau de 96 points (6 px, z = -2) présent sous les
  entités ; rayon 3200 → 3200 (grâce 60 s) → 1809 à 165 s → 420 (plancher) ; hors zone
  le joueur perd exactement 8 PV par seconde et le bandeau passe en rouge « HORS ZONE ! »
  puis revient à « ZONE — m:ss » dedans ; hors zone, la direction d'un bot pointe vers le
  centre `(0,-1)` ; pastille verte pour le joueur local, rouge pour un bot. Anneau et
  bandeau vérifiés aussi en partie en direct (zone ramenée temporairement à 420 px pour
  cadrer la preuve), 0 erreur et 0 avertissement à l'exécution.
- Brique « identités de clans et contre » : capacité choisie d'après le clan dès la
  création (`WARRIOR → FUREUR`, `SCOUT → DASH`, `ENGINEER → TOURELLE` + `MUR`) ; FUREUR
  passe la mêlée à ×1,6 et la vitesse à ×1,2 pendant 6 s (recharge 20 s, second appui
  refusé) ; DASH déplace le joueur de **300 px exactement** en 0,2 s (vitesse imposée
  1500 px/s) et la caméra de l'Éclaireur passe à **1,312** (1,6 × 0,82) ; la mêlée passe
  de **21,65 dégâts à 18 px** à **17,15 dégâts à 50 px** (bout portant ×1,26) ; la tourelle
  enlève **12 PV toutes les 0,8 s** à un adversaire à 150 px et expire en 12 s ; le mur
  (120 × 22, couche 16) bloque le passage et encaisse les flèches pendant 10 s.
  Vérifié aussi en partie en direct : les boutons **TOURELLE**/**MUR** (Éclaireur et
  Guerrier n'en ont qu'un), le texte de recharge (« TOURELLE  22 s ») et le popup
  « FUREUR ! ».
- Brique « bots et fin de partie » : en solo l'effectif suit le réglage (7 → **7 bots**,
  humains = 1), les places libres se calculent comme `8 - humains`, tous les bots sont
  enregistrés dans `World.bots` ; protection d'atterrissage à **6 s** (un coup de 40 ne
  retire rien, contour cyan 3,5 px, un bot à 120 px ne trouve **aucune cible**) ; après la
  protection, un coup de 20 retire bien 20 et le bot reprend le joueur pour cible ;
  victoire **fausse** tant qu'un bot vit, puis **vraie** (« VICTOIRE ! », écran vert)
  une fois tous les bots morts.
- Brique « sons secs » : les quatre échantillons font 0,22 / 0,18 / 0,20 / 0,30 s en 16 bits
  mono 22 050 Hz (4 851 à 6 615 échantillons), crêtes 0,63 / 0,80 / 0,66 / 0,42 (aucune
  saturation) et une décroissance mesurée de l'attaque à la fin : **0,63 → 0,036** pour la
  hache, **0,66 → 0,080** pour la chair (le « sec » cherché) ; en jeu, un coup de hache
  joueur remplit le cache du son de bois, un rocher celui de la pierre, un tir d'arc celui
  de la corde, un coup de poing sur un bot celui de la chair, un coup reçu aussi (jusqu'à
  **6 sons simultanés** sans coupure), et **un bot qui frappe un arbre ne joue rien**.
- Brique « ambiance et personnage » : ombres douces vérifiées (textures 34/52/80 px, alpha
  0,37-0,39 au centre et **0 au bord**, 620/620 ressources ombrées), glow à 0,80 / 0,18 /
  0,60 en mode Canvas ; vue oblique mesurée (`zoom = (1,6 ; 1,152)` soit ×0,72, éclaireur
  `(1,312 ; 0,945)`) ; corps **blanc translucide** (0,94 / 0,97 / 1,0 / 0,85), repère de
  visée à 4 enfants (arme, viseur, **2 mains**), halo et traînée présents, étiquettes et
  arbres redressés (×1,389) tandis que les ombres restent couchées ; animations mesurées :
  respiration (échelle 1,015 au repos), inclinaison (rotation 0,1 rad et décalage 4 px en
  mouvement), recul (position ramenée à ~0 en 1,2 s), flash d'impact (modulate 1,756 puis
  retour au blanc) ; 0 erreur et 0 avertissement en partie.
- Non vérifié : le chemin **client** ENet (nécessite deux machines/processus) ; aucune  suite de tests automatisés (supprimée pour la règle 1) : la vérification passe par des
  parties en direct et des sondes headless.

## Portage jouable en 3D isométrique (bêta solo)

`res://src/world/prototype_3d.tscn` conserve désormais une première tranche jouable des
règles 2D, portée sur `CharacterBody3D` : personnage au choix du clan du menu, bots IA
(5–10 selon le curseur), arbres/rochers récoltables, bois/pierre, craft Lance/Arc/Bouclier,
combat mêlée/projectiles, capacités de clan, dégâts de zone et écran de fin via le HUD 3D.
Le terrain est un plateau orthographique 24×24 en tuiles stylisées ; arbres, rochers,
maisons et personnages sont faits de primitives natives Godot. La version 2D reste intacte.
Le bouton **ESSAYER LA VERSION 3D (BÊTA)** lance cette variante depuis le menu en Solo.

Le 3D suit désormais aussi le largage en avion (embarquement, saut, chute contrôlée et
atterrissage), les capacités d'Ingénieur (tourelle et mur posés), les effets de combat
(anneaux d'impact, popups, secousses de caméra), les sons synthétisés (chute, impact,
tir) et le zoom souris du camera. Le nombre de ressources passe à 620. Il reste non porté :
les contrôles tactiles (joysticks virtuels), les ombres/glows/trails par personnage et la
réplication ENet/GD-Sync ; le multijoueur 3D n'est pas activé.

- `src/world/prototype_3d.gd` / `prototype_3d_population.gd` / `prototype_3d_zone.gd` :
  boucle du match, bots/ressources et zone.
- `src/world/prototype_3d_builder.gd` / `prototype_3d_resource.gd` : plateau et éléments 3D.
- `src/player/prototype_3d_actor.gd` / `prototype_3d_combat.gd` / `prototype_3d_bot.gd` :
  joueurs, stats, récolte/craft/combat et IA.
- `src/weapons/prototype_3d_projectile.gd`, `src/ui/prototype_3d_hud.gd` : tirs et interface.
- `src/world/prototype_3d_plane.gd` / `prototype_3d_drop.gd` : avion et chute contrôlée.
- `src/world/prototype_3d_effects.gd` : anneaux d'impact, popups et secousses de caméra.
- `src/world/prototype_3d_deployable.gd` : tourelle et mur de l'Ingénieur.

### Étapes validées (bêta solo)
- Menu → lancement scène 3D : ✅
- Déplacement joueur (WASD/flèches) : ✅
- Boule de collecte arbre → bois ajouté : ✅
- Craft Lance/Arc/Bouclier (ressources consommées) : ✅
- Combat mêlée (PV bots diminuent) : ✅
- Projectile-arrow (PV ciblé diminuent) : ✅
- Zone de rétrécissement (dommages en dehors) : ✅
- Victoires lorsque plus de bots adverses : ✅
- HUD 3D affiche PV/bois/pierre/arme/bots restants : ✅

### Scripts respectant la règle < 150 lignes
- `src/player/prototype_3d_actor.gd` : 142 lignes ✅
- `src/player/prototype_3d_bot.gd` : 83 lignes ✅
- `src/player/prototype_3d_combat.gd` : 96 lignes ✅
- `src/world/prototype_3d.gd` : 96 lignes ✅
- `src/world/prototype_3d_builder.gd` : 119 lignes ✅
- `src/world/prototype_3d_population.gd` : 92 lignes ✅
- `src/world/prototype_3d_resource.gd` : 88 lignes ✅
- `src/world/prototype_3d_zone.gd` : 60 lignes ✅
- `src/weapons/prototype_3d_projectile.gd` : 59 lignes ✅
- `src/ui/prototype_3d_hud.gd` : 75 lignes ✅

Aucun avertissement script ni erreur runtime nouveau pendant les essais ; le pilote
audio de cette machine demeure en mode dummy (limitation environnementale).

## 7. Prochaines briques proposées
1. **Carte, Maison et Essence** : zone centrale sécurisée (abri lumineux + établi de craft
   + coffre), villes/zones reliées par des routes, bidons d'essence, ennemis/zombies, et
   jauge d'essence qui se vide en s'éloignant (le retour à la Maison sécurise le butin).
   `SoftShadow`, `SoftGlow` et `Oblique` sont déjà prêts pour ces nouveaux éléments.
2. **Trois armes à effets marqués** : Lame Lumineuse (arc de cercle au corps-à-corps),
   Fusil à Impulsion (projectiles rapides, traînée brillante, étincelles à l'impact) et
   Lance-Flammes/Plasma (jet de particules colorées) — à brancher sur `Crafting` et
   `Projectile`, qui acceptent déjà des statistiques par arme.
3. **Marqueur d'ennemi hors écran** (flèche en bord d'écran vers le danger le plus proche).
4. **Test du chemin client ENet** à deux processus, puis publication web
   (`gl_compatibility` est déjà le renderer du projet).
