class_name Prototype3DCharacterFeel
extends RefCounted

## Réglages partagés du "game feel" pour tous les personnages jouables.
## Centralise les constantes pour garder un comportement uniforme.

const ACCEL_TIME: float = 0.2
const DECEL_TIME: float = 0.28
const TURN_SPEED: float = 10.0

const COYOTE_TIME: float = 0.12
const JUMP_BUFFER_TIME: float = 0.16
const JUMP_BUFFER_MAX: int = 2
const JUMP_VELOCITY: float = 8.2
const JUMP_CUT_MULTIPLIER: float = 0.45 # saut court quand on relâche tôt

const CAMERA_FOLLOW_DELAY: float = 0.2

const ANIM_BLEND_IDLE: float = 0.18
const ANIM_BLEND_MOVE: float = 0.16
const ANIM_BLEND_ACTION: float = 0.14

const SUPER_HITSTOP: float = 0.5
const SQUASH_JUMP: Vector3 = Vector3(0.86, 1.18, 0.86)
const SQUASH_LAND: Vector3 = Vector3(1.18, 0.84, 1.18)
const SQUASH_RECOVER_TIME: float = 0.14
