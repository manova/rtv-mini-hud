extends "res://FakeAI.gd"

var host: Node
func _ready() -> void: host = get_node("/root/AIDirectorBoot")

func WeaponDamage(hitbox: String, damage: float, vector: Vector3, id: Node3D):
	if host: host.hits += 1
	super(hitbox, damage, vector, id)

func ExplosionDamage(direction, id: Node3D):
	if host: host.hits += 1
	super(direction, id)

func Death(direction, force):
	var was_dead := dead
	super(direction, force)
	if host and not was_dead: host.deaths += 1
