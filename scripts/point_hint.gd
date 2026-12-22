extends Control

# "Click to point", shown only while the player can point at someone.

@onready var controller: Node = $"../../RoundController"


func _process(_delta: float) -> void:
	visible = controller.rhythm.phase == &"pressure"
