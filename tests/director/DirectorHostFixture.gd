extends Node

var hits := 0
var deaths := 0

func bleed_out(ai) -> void:
	ai.health = 0.0
	ai.Death(Vector3.UP, 40.0)
