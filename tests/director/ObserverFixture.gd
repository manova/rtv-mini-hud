extends "res://rtv-mini-hud/KillObserver.gd"
# Trust only the exact fixture bytes in this test subclass. The shipped observer
# retains the released hashes. All remaining script, root, and event checks are real.
var fixture_digests: Dictionary

func _director_source_matches(script: Script, path: String, _digest: String) -> bool:
	return super(script, path, fixture_digests[path])

func start(owner: Node, metro: Object, base: Script) -> void:
	_owner = weakref(owner)
	_lib = metro
	_script = base
	_fixture_contract = true
	_valid = true
	_add("ai-weapondamage-pre", _weapon_before, LATE)
	_add("ai-weapondamage-post", _weapon_after, EARLY)
	_add("ai-explosiondamage-pre", _explosion_before, LATE)
	_add("ai-explosiondamage-post", _explosion_after, EARLY)
	_add("ai-death-pre", _death_before, EARLY)
	_add("ai-death-pre", _death_native_before, LATE)
	_add("ai-death-post", _death_native_after, EARLY)
	_add("ai-death-post", _death_after, LATE)
