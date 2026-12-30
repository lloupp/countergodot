class_name WeaponDataBase
extends Resource
## WeaponData (Resource) — data-driven definition of a single weapon.
# Instances live under res://resources/weapons/*.tres and are referenced by each weapon
# scene (Pistol.tscn, Rifle.tscn, Knife.tscn) via the `weapon_data` property. Keeping stats
# in Resources makes it trivial to add new weapons without touching code: drop a .tres file,
# instantiate it under a Weapon.gd node, done. See README "Como adicionar novas armas".

## Display name (e.g. "Pistol"). @export is visible in the Inspector for tuning.
@export var name := "Weapon"
## Base damage applied to a victim on hit.
@export_range(0, 500, 1) var damage := 34
## Minimum time between shots in seconds (lower = faster fire). @export for tuning speed.
@export var fire_rate: float = 0.25
## Spread angle in degrees when not aiming (reduced while aiming). @export_range(0,60)
@export_range(0.0, 30.0, 0.1) var spread: float = 4.0
## Ammo per magazine; 0 means infinite (e.g. knife / hitscan melee).
@export var ammo_max: int = 12
## Reserve ammunition carried outside the current magazine.
@export var reserve_ammo: int = 36
## Time in seconds to reload when ammo is unavailable or player presses R. @export for tuning speed.
@export var reload_time: float = 1.4
## Whether this weapon fires via raycast (hitscan) as opposed to melee collision detection.
@export var hitscan := true
## Optional third-person/first-person mesh resource shown in the hands.
@export var model_path := ""
## Path to the shot sound clip (CC0). @export_file("audio/*") — leave blank for silent placeholder.
@export_file("audio/*") var sound_fire := ""
## Path to the reload sound clip (CC0). Leave blank for a silent placeholder weapon.
@export_file("audio/*") var sound_reload := ""

## True while aiming down sights (reduced spread, slower movement) — set by WeaponsManager.
var is_aiming := false


func _init() -> void:
	# Normalise defaults so empty/placeholder .tres files still behave sensibly.
	if fire_rate <= 0.0:
		fire_rate = 0.25
	if damage < 0:
		damage = 0
