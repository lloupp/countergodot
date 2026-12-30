# WeaponsManager — holds 3 weapon nodes, handles fire/reload/switch (Player calls it).
class_name WeaponsManager
extends Node

var _weapons: Array[Node] = []
var _idx := 0
var _owner_ref: Node3D

func set_owner_ref(ref: Node3D) -> void:
	_owner_ref = ref
	for c in get_children():
		if c is Node3D: _weapons.append(c)
	_weapons.sort_custom(func(a, b): return a.name < b.name)
func try_fire(owner: Node3D) -> void:
	var cam := owner.get_node_or_null("Head/Camera3D") as Camera3D
	if _weapons.size() > _idx and _weapons[_idx].has_method("fire"):
		_weapons[_idx].fire(owner, cam)
func reload() -> void:
	if _weapons.size() > _idx and _weapons[_idx].has_method("reload"): _weapons[_idx].reload()
func next_weapon() -> void:
	if _weapons.is_empty(): return
	_idx = (_idx + 1) % _weapons.size()
	for w in _weapons: w.visible = false
	_weapons[_idx].visible = true
	if _owner_ref and _owner_ref.has_signal("weapon_changed"):
		_owner_ref.emit_signal("weapon_changed", _weapons[_idx])
func current_name() -> String:
	return str(_weapons[_idx].name) if not _weapons.is_empty() else ""
