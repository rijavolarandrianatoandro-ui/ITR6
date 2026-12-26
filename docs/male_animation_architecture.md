# Architecture des animations du personnage male

Ce document décrit l'architecture des animations du personnage male (`res://Assets/Villageois.fbx`), conformément aux consignes de `male_animation.txt`.

## Cartes d'animation (bibliothèque `""` de chaque `AnimationPlayer`)

| Clé | Fichier source | Usage |
| --- | --- | --- |
| `cycle_0` | `res://Assets/Animation/Idle Style/Looking.fbx` | Première animation (idle "looking") |
| `btn_jump` | `res://Assets/Animation/Jump.fbx` | Bouton JUMP |
| `btn_attack` | `res://Assets/Animation/Fight Animation/Back Flip To Uppercut.fbx` | Bouton 1 (combat) |
| `btn_ability` | `res://Assets/Animation/Fight Animation/Martelo 3.fbx` | Bouton 2 (combat) |
| `btn_fist` | `res://Assets/Animation/Fight Animation/Flying Kick.fbx` | Bouton 👊 (combat) |

Le super (niv. 4) a été supprimé.

## Mapping des actions du code

| Action du code | Clip joué |
| --- | --- |
| Saut (`jump_requested`) | `btn_jump` |
| Attaque / poing (`attack()`, `fist_attack()`) | `btn_attack`, `btn_fist` |
| Action / récolte (`do_action()`, `harvest()`) | `btn_jump` (fallback) |
| Capacité (`cast_ability(slot 0)`) | `btn_ability` |

## Fichiers sources

- Idle : `Assets/Animation/Idle Style/Looking.fbx`
- Jump : `Assets/Animation/Jump.fbx`
- Combat : `Assets/Animation/Fight Animation/Back Flip To Uppercut.fbx`, `Martelo 3.fbx`, `Flying Kick.fbx`

## Remarques

- Les clips sont retargetés sur le squelette du modèle (mêmes règles que les animations existantes).
- Les animations de locomotion complètes (idle/run alternées) ne sont pas présentes dans le projet ; seule l'animation "looking" est disponible comme première animation.

## Remarque sur les squelettes

Les modèles GLB du projet (ex. `toamasina_archer.glb` et les autres) importent un `Skeleton3D` **sans os**. Pour que les animations des clips FBX puissent être retargetées, le contrôleur `Prototype3DAnimationController` crée automatiquement les os manquants (mêmes noms que ceux des clips, ex. `mixamorig_Hips`) via `Skeleton3D.add_bone()`. Les clips retargetés contiennent alors des tracks (> 0) et l'animation fonctionne au niveau du squelette.

`res://Assets/Villageois.fbx` (modèle du personnage « male ») importe un squelette avec les os `mixamorig_*` : aucun os n'a besoin d'être ajouté pour ce modèle, les clips retargetés s'appuient directement sur ce squelette.
