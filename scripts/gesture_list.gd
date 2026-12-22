@tool
class_name GestureList
extends Resource

# Every gesture in the game, in one list (res://gestures.tres). The player's keys, the level
# dropdown, random rounds, the rhythm lane pictures and labels all read from here.
#
# To add a gesture:
# 1. Project Settings > Input Map: add an action with the gesture's name and give it a key.
# 2. body_template.tscn > AnimationPlayer: add an animation with the same name.
# 3. gestures.tres: add an entry to Gestures with that name, its word and its key's picture.
#
# A move with two keys together needs no key of its own: skip step 1 and fill in Two Keys in step 3.
#
# New hand shapes: put hand_<name>.png in assets/hands/blue, purple and yellow, add <name> to
# hand_pose in face_sprites.gd, then key FaceSprites > Hand Pose in the animation.
# tools/cut_hands.py cuts a sheet of hands on white into all three colours.

const PATH := "res://gestures.tres"

@export var gestures: Array[GestureInfo] = []

static var _list: GestureList


static func get_list() -> GestureList:
	if _list == null:
		_list = load(PATH) as GestureList
	return _list


func actions() -> Array[StringName]:
	var result: Array[StringName] = []
	for gesture in gestures:
		if gesture != null:
			result.append(gesture.action)
	return result


# Only the gestures with a key of their own.
func key_actions() -> Array[StringName]:
	var result: Array[StringName] = []
	for gesture in gestures:
		if gesture != null and not gesture.is_two_keys():
			result.append(gesture.action)
	return result


# The move made by pressing these two gestures' keys together, or empty when there is none.
func two_key_move(first: StringName, second: StringName) -> StringName:
	for gesture in gestures:
		if gesture != null and gesture.is_two_keys() and first != second and first in gesture.two_keys and second in gesture.two_keys:
			return gesture.action
	return &""


func random_actions() -> Array[StringName]:
	var result: Array[StringName] = []
	for gesture in gestures:
		if gesture != null and gesture.in_random_rounds:
			result.append(gesture.action)
	return result


func find(action: StringName) -> GestureInfo:
	for gesture in gestures:
		if gesture != null and gesture.action == action:
			return gesture
	return null
