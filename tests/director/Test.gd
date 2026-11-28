extends SceneTree

const Base = preload("res://FakeAI.gd")
const Director = preload("res://mods/AIDirector/AIDirectorAI.gd")
const DirectorHost = preload("res://mods/AIDirector/AIDirectorMod.gd")
const Unknown = preload("res://UnknownAgent.gd")
const ReplayedObserver = preload("res://ObserverFixture.gd")
const Metro = preload("res://FakeMetro.gd")
class Data extends Resource:
	var menu := false
	var isDead := false

var map: Node3D
var player: Node3D
var rival: Node3D
var director_host: Node
var metro: Node
var observer: RefCounted
var fixture_digests: Dictionary
var failures := 0
var checks := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, description: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(description + " | reason: " + observer.reason)

func fresh(dev: bool) -> void:
	if observer: observer.uninstall()
	if metro: metro.free()
	metro = Metro.new()
	metro._developer_mode = dev
	root.add_child(metro)
	Engine.set_meta("RTVModLib", metro)
	observer = ReplayedObserver.new()
	observer.fixture_digests = fixture_digests
	observer.sync_state(Data.new())
	observer.start(map, metro, Base)
	# Trust no unknown or unpaired claims; the default starts at zero.
	check(observer.read().value == "0", "fresh observer starts at zero")

func victim(script: Script = Director) -> Node3D:
	var ai: Node3D = script.new()
	ai.variant.faction = 1
	map.add_child(ai)
	return ai

func hit(ai, actor: Node3D, damage: float) -> void:
	ai.WeaponDamage("Torso", damage, Vector3.UP, actor)

func run() -> void:
	director_host = DirectorHost.new()
	director_host.name = "AIDirectorBoot"
	root.add_child(director_host)
	var agent_script: Script = Director
	var host_script: Script = DirectorHost
	fixture_digests = {agent_script.resource_path: agent_script.source_code.sha256_text(),
		host_script.resource_path: host_script.source_code.sha256_text()}
	map = Node3D.new()
	root.add_child(map)
	current_scene = map
	var core := Node.new()
	core.name = "Core"
	map.add_child(core)
	var camera := Node.new()
	camera.name = "Camera"
	core.add_child(camera)
	player = Node3D.new()
	player.name = "ID"
	camera.add_child(player)
	player.add_to_group("Player")
	rival = Node3D.new()
	map.add_child(rival)

	for dev in [false, true]:
		fresh(dev)
		var ai := victim()
		var host_deaths: int = director_host.deaths
		hit(ai, player, 25.0)
		check(observer.read().value == "0" and not ai.dead, "nonlethal player hit is not credited")
		hit(ai, player, 75.0)
		check(observer.read().value == "1" and ai.dead and ai.death_calls == 1 and director_host.deaths == host_deaths+1, "subclass final blow counts exactly once through super")
		hit(ai, player, 100.0)
		ai.ExplosionDamage(Vector3.UP, player)
		check(observer.read().value == "1", "corpse repetitions do not increment")
		var grenade := victim()
		grenade.ExplosionDamage(Vector3.UP, player)
		check(observer.read().value == "2" and grenade.dead, "direct player explosion counts")
		var vanilla := victim(Base)
		hit(vanilla, player, 100.0)
		check(observer.read().value == "3", "vanilla target still counts")

		fresh(dev)
		var assist := victim()
		hit(assist, player, 40.0)
		hit(assist, rival, 60.0)
		check(observer.read().value == "0" and assist.dead, "rival finishing a player-damaged target gives zero credit")

		for shooter in [player, rival]:
			fresh(dev)
			var bleeding := victim()
			hit(bleeding, shooter, 35.0)
			director_host.bleed_out(bleeding)
			check(bleeding.dead and observer.count == 0 and observer.read().value == "N/A", "unpaired bleed-out gives no invented credit and no complete total")
			check(observer.reason.contains("outside observed damage"), "trace identifies unwitnessed AI Director death")
			hit(victim(), player, 100.0)
			check(observer.read().value == "N/A", "later direct kill cannot make an incomplete total complete")

		fresh(dev)
		hit(victim(Unknown), player, 100.0)
		check(observer.count == 0 and observer.read().value == "N/A", "unknown inheritor rejected")
		fresh(dev)
		var unobserved := victim(Unknown)
		unobserved.Death(Vector3.UP, 40.0)
		check(observer.count == 0 and observer.read().value == "N/A", "unknown unpaired death not silently ignored")

		fresh(dev)
		var changed := victim()
		check(observer._reviewed_director_script(changed, Director), "reviewed fixture accepted and cached")
		var old_source: String = agent_script.source_code
		agent_script.source_code += "\n# unreviewed change\n"
		hit(changed, player, 100.0)
		check(observer.count == 0 and observer.read().value == "N/A", "edited subclass rejected even on cache hit")
		agent_script.source_code = old_source
		fresh(dev)
		var changed_during := victim()
		var old_host_source: String = host_script.source_code
		changed_during.helper = func(): host_script.source_code += "\n# changed during observed damage\n"
		hit(changed_during, player, 100.0)
		check(observer.count == 0 and observer.read().value == "N/A", "host source change during event rejected")
		host_script.source_code = old_host_source
		fresh(dev)
		var detached_host := victim()
		detached_host.host = null
		hit(detached_host, player, 100.0)
		check(observer.count == 0 and observer.read().value == "N/A", "target not bound to reviewed autoload rejected")

	observer.uninstall()
	Engine.remove_meta("RTVModLib")
	print("DIRECTOR_RESULT ", JSON.stringify({"checks":checks, "failures":failures}))
	quit(1 if failures else 0)
