extends Node

# Remembers how each chapter began the last time you got to it, so you can start from there on the menu
# (START, then STORY), and gives you a rank at the end of each chapter.
# Both are saved in GlobalAudio: chapter_starts and chapter_ranks.

@export_group("Ranks")
# S: this share of your moves (0 to 1) was Perfect, and you made no mistakes.
@export_range(0.0, 1.0, 0.05) var perfects_for_s: float = 0.5
# A: at most this share of your moves was a mistake. Everything else is B.
@export_range(0.0, 1.0, 0.01) var mistakes_for_a: float = 0.12
@export_group("")

const RANKS: Array[String] = ["B", "A", "S"]

@onready var controller: Node = get_parent()
@onready var toast: Node = $"../../Screen/UnlockToast"

var votes: Node:
	get:
		return controller.votes
var break_time: Node:
	get:
		return controller.break_time
var player: Node:
	get:
		return controller.player


# --- Ranks ---

# Shows the rank for the chapter you just finished, and keeps it when it is your best so far.
func give_rank(chapter: int, stats: Dictionary) -> void:
	var rank := rank_for(stats)
	toast.announce_rank(chapter, rank)
	if RANKS.find(rank) > RANKS.find(GlobalAudio.chapter_ranks.get(chapter, "")):
		GlobalAudio.chapter_ranks[chapter] = rank
		GlobalAudio.saveVolumes()


func rank_for(stats: Dictionary) -> String:
	if stats.misses == 0 and stats.perfects >= stats.beats * perfects_for_s:
		return "S"
	return "A" if stats.misses <= stats.beats * mistakes_for_a else "B"


# --- Where each chapter starts ---

# Called when a chapter's first round is about to begin.
func remember(chapter: int) -> void:
	if chapter < 2:
		# Chapter 1 always starts the same way. This only saves the lines you have read so far.
		GlobalAudio.saveVolumes()
		return
	var names := func(people: Array) -> Array: return people.map(func(person: Node) -> String: return String(person.name))
	GlobalAudio.chapter_starts[chapter] = {
		"sat_with": Array(break_time.sat_with.duplicate()),
		"handshakes": break_time.handshakes.duplicate(true),
		"choice": break_time.chapter_two_choice,
		"person": break_time.chapter_two_person,
		"excluded": names.call(votes.excluded),
		"allies": names.call(votes.seats.keys().filter(func(person: Node) -> bool: return person.get_node("FaceSprites").is_ally)),
		"gave_in": player.gave_in,
		"times_quiet": player.times_quiet,
		"stood_up": player.stood_up,
		"was_pointed_at": votes.player_was_pointed_at,
		"group_softened": votes.group_softened,
		"friend_defended": controller.friend_defense_played,
		"mask_cracks": controller.mask_cracks,
	}
	GlobalAudio.saveVolumes()


# Puts everything back the way it was when you got to this chapter. Everyone is still hidden at this moment.
func bring_back(chapter: int) -> void:
	var state: Dictionary = GlobalAudio.chapter_starts.get(chapter, {})
	break_time.sat_with.assign(state.get("sat_with", []))
	break_time.handshakes = state.get("handshakes", {}).duplicate(true)
	break_time.chapter_two_choice = state.get("choice", &"")
	break_time.chapter_two_person = state.get("person", "")
	controller.dialogue.them_name = break_time.chapter_two_person
	player.gave_in = state.get("gave_in", false)
	player.times_quiet = state.get("times_quiet", 0)
	player.stood_up = state.get("stood_up", false)
	player.quick_pointing = true
	votes.player_was_pointed_at = state.get("was_pointed_at", false)
	votes.group_softened = state.get("group_softened", false)
	controller.friend_defense_played = state.get("friend_defended", true)
	for i in state.get("mask_cracks", 0):
		controller.show_mask_crack()
	# Someone may be gone from the Npcs list since then. They are just skipped.
	for person: Node2D in votes.seats.keys():
		if String(person.name) in state.get("allies", []):
			person.get_node("FaceSprites").become_ally()
		if String(person.name) in state.get("excluded", []):
			votes.leave_out_at_once(person)
	# Moves from the chapters before are not new any more.
	for index in chapter - 1:
		controller.rhythm.already_knows(controller.chapters[index].levels)
	player.set_pointing_pressure(0, votes.npc_animations.size())
