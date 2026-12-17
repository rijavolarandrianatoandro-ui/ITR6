class_name PeerRegistry
extends RefCounted

## Classeur des pairs connectés : identifiant de pair -> numéro de clan.
## Responsabilité unique : retenir et rendre cette petite table, sans réseau.

var _clans: Dictionary = {}


func set_clan(peer_id: int, clan_id: int) -> void:
	_clans[peer_id] = clan_id


func clan_of(peer_id: int) -> int:
	return int(_clans.get(peer_id, ClanData.Clan.WARRIOR))


func erase(peer_id: int) -> void:
	_clans.erase(peer_id)


func clear() -> void:
	_clans.clear()


func ids() -> Array[int]:
	var result: Array[int] = []
	for peer_id: int in _clans.keys():
		result.append(peer_id)
	return result


func size() -> int:
	return _clans.size()
