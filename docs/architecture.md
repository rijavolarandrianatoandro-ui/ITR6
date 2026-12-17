# ITR 2006 — Prototype « Tir & Survie » (Godot 4.8, 2D vue de dessus)

Prototype jouable d'un jeu de tir/survie top-down **100 % formes géométriques** :
aucun asset externe (pas de sprites, pas de polices, pas de sons importés).

Scène principale : `res://src/ui/main_menu.tscn` (F5 dans l'éditeur).

---

## 1. Règles du projet et état de conformité

| Règle | État |
|---|---|
| 1. Aucun fichier brouillon, aucun fichier à la racine (`test*`, `temp*`) | ✅ respecté (doc déplacée dans `docs/`) |
| 2. Architecture `res://src/` : `core/`, `player/`, `weapons/`, `world/`, `ui/` | ✅ respecté |
| 3. Scripts < 150 lignes, une responsabilité, typage strict, commentaires FR | ✅ respecté : 40 scripts, 90 lignes en moyenne, le plus long fait 149 lignes |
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

| Clan | Forme / couleur | PV | Vitesse | Mêlée | Récolte | Portée | Craft |
|---|---|---|---|---|---|---|---|
| **Guerrier** | carré rouge | 160 | 190 | 26 | 12 | ×1.00 | ×1.0 |
| **Éclaireur** | triangle vert | 110 | 260 | 16 | 14 | ×1.45 | ×1.0 |
| **Ingénieur** | hexagone bleu | 130 | 205 | 18 | 30 | ×1.15 | **×0.7 (-30 %)** |

### Biomes (couleur = vitesse du joueur)

| Biome | Couleur | Vitesse |
|---|---|---|
| Eau | bleu profond | ×0.45 (ralentit) |
| Sable | beige | ×0.95 |
| Herbe | vert | ×1.00 |
| Roche | gris | ×0.70 |

### Ressources et craft

| Ressource | Forme | PV | Butin |
|---|---|---|---|
| Arbre | carré vert foncé + tronc | 60 | 6 bois |
| Rocher | carré gris + éclat clair | 110 | 5 pierre |

| Recette | Coût (Guerrier / Éclaireur) | Coût (Ingénieur) | Effet |
|---|---|---|---|
| Lance en bois | 20 bois | 14 bois | mêlée rapide (portée 66) |
| Arc primitif | 30 bois + 10 pierre | 21 + 7 | projectile (24 dégâts, 620 px/s) |
| Bouclier d'écorce | 15 bois + 30 pierre | 10 + 21 | bouclier visuel, +40 PV max |

---

## 3. Contrôles

| Action | Tactile (HUD) | Clavier / souris |
|---|---|---|
| Déplacement + visée | joystick analogique (bas gauche, addon *Virtual Joystick DX*) | `WASD` / flèches |
| Tirer / Attaquer | bouton **TIR** | `Espace` |
| Action (sauter, récolter, craft) | bouton **ACTION** (contextuel) | `E` |
| Annuler | bouton **ANNULER** | `Échap` |
| Craft rapide | bouton **CRAFT** | `C` |
| Zoom caméra | boutons **+ / −** | molette |
| Rejouer / Menu | écran de mort | `R` / `Retour arrière` |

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
│   └── peer_registry.gd    table pair -> clan
├── player/   héros découpé en composants à responsabilité unique
│   ├── player.gd / .tscn   façade : état, boucle, API publique, signaux
│   ├── player_stats.gd     application du bloc de statistiques du clan
│   ├── player_health.gd    PV, bouclier, mort
│   ├── player_inventory.gd bois, pierre, craft, arme équipée
│   ├── player_visuals.gd   polygones, arme, bouclier, barre de vie, libellé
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
    └── craft_menu.gd / .tscn   panneau de craft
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
- Non vérifié : le chemin **client** ENet (nécessite deux machines/processus) ; aucune
  suite de tests automatisés (supprimée pour la règle 1) : la vérification passe par des
  parties en direct et des sondes headless.

## 7. Prochaines briques proposées
1. Contenu : réplication des bots en multijoueur, second stick de visée indépendant,
   sons (un addon de sons est déjà installé mais volontairement non utilisé).
2. Équilibrage : courbes de dégâts, nombre de ressources, vitesse des bots.
3. Test du chemin client ENet à deux processus, puis publication web (`gl_compatibility`
   est déjà le renderer du projet).
