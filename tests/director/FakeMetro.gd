extends Node

var _caller
var _hooks := {}
var _wrapper_active := {}
var _dispatch_counts := {}
var _hooked_bases := {}
var _any_mod_hooked := true
var _developer_mode := false
var _seq := 0
var _id := 0

func seq() -> int: return _seq

func _hook_base_of(name: String) -> String:
	for suffix in ["-pre", "-post", "-callback"]:
		if name.ends_with(suffix): return name.trim_suffix(suffix)
	return name

func hook(name: String, cb: Callable, priority: int) -> int:
	_id += 1
	_hooked_bases[_hook_base_of(name)] = true
	if not _hooks.has(name): _hooks[name] = []
	_hooks[name].append({"callback":cb, "priority":priority, "id":_id})
	_hooks[name].sort_custom(func(a,b): return a.priority < b.priority)
	return _id

func _get_hooks(_name: String) -> Array: return []
func _dispatch_deferred(_name: String, _args: Array) -> void: pass

func _dispatch(name: String, args: Array) -> void:
	for row in _hooks.get(name, []):
		_seq += 1
		row.callback.callv(args)

func unhook(id: int) -> void:
	for name in _hooks:
		_hooks[name] = _hooks[name].filter(func(row): return row.id != id)
