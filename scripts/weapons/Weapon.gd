# Weapon node (Node3D) — one instance per weapon, data from WeaponData resource.
class_name Weapon
extends Node3D

@export var weapon_data: Resource
var _ammo := 0
var _cooldown := 0.0

func _ready() -> void:
	if weapon_data and weapon_data.get("ammo_max") if weapon_data else 12 > 0:
		_ammo = int(weapon_data.ammo_max)
func fire(owner: Node3D, from_camera: Camera3D) -> bool:
	if not weapon_data or _cooldown > 0.0: return false
	var max_ammo := int(weapon_data.get("ammo_max") if weapon_data else 12)
	if max_ammo > 0 and _ammo <= 0: return false
	_cooldown = float(weapon_data.get("fire_rate") if weapon_data else 0.25)
	if max_ammo > 0: _ammo -= 1
	# Hitscan: ray from camera forward; melee (knife) uses short range.
	var origin := from_camera.global_position if from_camera else global_position
	var dir: Vector3 = -from_camera.global_transform.basis.z if from_camera else -global_transform.basis.z
	var dist := float(weapon_data.get("range") if weapon_data else 60.0) if weapon_data.has_method("get") else 60.0
	dist = 2.5 if not bool(weapon_data.get("hitscan") if weapon_data else true) else dist
	var space := get_world_3d().direct_space_state
	var exclude: Array[RID] = [owner.get_rid()] if owner is CollisionObject3D else []
	var hit := PhysicsRayQueryParameters3D.create(origin, origin + dir * dist, 0xFFFFFFFF, exclude)
	hit.collision_mask = 7 # World+Player+Enemy layers (1|2|4)
	var res := space.intersect_ray(hit)
	if res and res.has("collider") and res["collider"].has_method("take_damage"):
		res["collider"].take_damage(int(weapon_data.get("damage") if weapon_data else 34), owner.get_team() if owner.has_method("get_team") else 0)
	return true
func reload() -> void:
	if weapon_data and int(weapon_data.get("ammo_max") if weapon_data else 12) > 0:
		_ammo = int(weapon_data.ammo_max)
func ammo() -> int: return _ammo
func _process(delta: float) -> void:
	if _cooldown > 0.0: _cooldown -= delta
