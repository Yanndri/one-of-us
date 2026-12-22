extends Node

# All messages live in this one dictionary, listed in round order.
# Edit text, speaker, reading_time, and optional wait_time here.
# wait_time pauses an awaiting caller, starting when the line is shown.
# Optional face: any slot on each character's FaceSprites, for example default, happy, smile,
# angry, sad_level_1 to sad_level_4 (lonely, disappointed, teary, crying), smug (smirk), smug_2 (sly),
# smug_3 (smug), fake_smile, scared, skeptical, grumpy, dizzy, panicked, joyful, starstruck,
# cheery, content, frustrated, bored, grin, kissy, puppy, relaxed, smirk, disappointed, lonely,
# hurt, guilty, ashamed, defeated, teary, sulking, heartbroken, left_out, silly, sighing.
# face_time is seconds from line start; omit it to keep the face until the line ends.
# Text can use BBCode: bold, italic, [color=red]red[/color], [wave]wave[/wave], [shake]shake[/shake].

#await dialogue.play_line(&"NPCAccusation", -1.0, speaker)
var messages: Dictionary = {
	# Friend introduces the leader's demonstration.
	# Opening: Friend welcomes the player before anyone else arrives.
	&"FriendGreeting": {
		"text": "Uy, you made it! Come sit with me.",
		"speaker": &"Friend1",
		"reading_time": 2.5,
		"wait_time": 2.5,
		"face": &"cheery",
		"face_time": 2.5,
	},
	&"PlayerGreeting": {
		"text": "Thanks... I don't really know anyone here.",
		"speaker": &"Player1",
		"reading_time": 2.5,
		"wait_time": 2.5,
		"face": &"sad_level_1",
	},
	&"FriendReassure": {
		"text": "You know [u]me[/u]. Just stick close.",
		"speaker": &"Friend1",
		"reading_time": 2.5,
		"wait_time": 2.5,
		"face": &"smile",
		"face_time": 2.5,
	},
	# The Leader states the group's rule before anything else.
	&"LeaderIntro": {
		"text": "A new face. Here, we all [u]move as one[/u]. Sabay-sabay.",
		"speaker": &"Leader",
		"reading_time": 3.0,
		"wait_time": 3.0,
		"face": &"smug_3",
	},
	&"Introduction": {
		"text": "Don't worry. [u]Watch[/u] him first, then [u]copy[/u] his moves.",
		"speaker": &"Friend1",
		"reading_time": 4.0,
		"wait_time": 4.0,
	},
	# Only one of these outcomes plays after the response.
	&"Success": {
		"text": "See? You've got this.",
		"speaker": &"Friend1",
		"reading_time": 3.0,
		"face": &"cheery",
		"face_time": 2.0,
	},
	# Failure exchange: the pointing NPC speaks, then Friend defends the player.
	# Gameplay replaces NPC1 with whichever NPC is actually pointing.
	&"NPCAccusation": {
		"text": "Hey, you're [color=#ff5555][shake rate=20 level=6]messing up[/shake][/color]!",
		"speaker": &"NPC1",
		"reading_time": 2.0,
		"wait_time": 3.5,
		"face": &"grumpy",
		"face_time": 3.0,
	},
	&"FriendDefense": {
		"text": "Hey, he's new! Don't [u]shame[/u] him!",
		"speaker": &"Friend1",
		"reading_time": 3.0,
		"wait_time": 3.5,
		"face": &"angry",
		"face_time": 3.2,
	},
	# Easy mode only: the first mistake in each Chapter 1 round is free.
	&"EasyFreeMistake": {
		"text": "That one's free. Let's try it again!",
		"speaker": &"Friend1",
		"reading_time": 2.5,
		"wait_time": 3.0,
	},
	&"TryAgain": {
		"text": "It's okay. Watch the [u]timing[/u] - we'll try again.",
		"speaker": &"Friend1",
		"reading_time": 3.0,
		"wait_time": 3.5,
	},

	# Chapter 1 round lines. RoundController picks which round each one plays on.
	&"Ch1Round2": {
		"text": "[shake rate=25 level=8]Faster![/shake]",
		"speaker": &"Leader",
		"reading_time": 1.5,
		"wait_time": 1.5,
	},
	&"Ch1Round3": {
		"text": "Let's make this more [u]difficult[/u].",
		"speaker": &"Leader",
		"reading_time": 2.5,
		"wait_time": 2.5,
		"face": &"smug_2",
		"face_time": 2.5,
	},
	&"Ch1Round3Cleared": {
		"text": "Wow, you're doing [wave amp=30 freq=5]good[/wave]!",
		"speaker": &"Friend1",
		"reading_time": 2.5,
		"wait_time": 2.5,
		"face": &"cheery",
		"face_time": 2.5,
	},

	# Chapter 1: after each cleared round, one more NPC points at the odd one out.
	# Gameplay replaces the speaker with the NPC who starts pointing.
	&"OddJoin1": {
		"text": "Ugh. They [color=#ff5555][shake rate=20 level=6]messed up[/shake][/color].",
		"speaker": &"NPC1",
		"reading_time": 2.5,
		"wait_time": 2.5,
		"face": &"smug_2",
		"face_time": 2.5,
	},
	&"OddJoin2": {
		"text": "Every [u]single[/u] time.",
		"speaker": &"NPC2",
		"reading_time": 2.5,
		"wait_time": 2.5,
		"face": &"skeptical",
		"face_time": 2.5,
	},
	&"OddJoin3": {
		"text": "...Yeah. I noticed they're [color=#ff5555][shake rate=20 level=6]messing up[/shake][/color]!",
		"speaker": &"NPC4",
		"reading_time": 2.5,
		"wait_time": 2.5,
		"face": &"smug_3",
	},
	# Everyone who can accuse is pointing at the player.
	&"GameOver": {
		"text": "That's it. You're [color=#ff5555]not one of us[/color].",
		"speaker": &"Leader",
		"reading_time": 3.0,
		"wait_time": 3.5,
		"face": &"smug",
		"face_time": 3.0,
	},

	# --- Chapter 2: The Odd One Out ---
	&"ChapterTwoIntro": {
		"text": "Alright, good. All of you are [u]great followers[/u]. Let's keep going.",
		"speaker": &"Leader",
		"reading_time": 3.0,
		"wait_time": 3.0,
	},
	# Gameplay replaces NPC1 with whichever NPC speaks first.
	&"OddAccusation": {
		"text": "They're [color=#ff5555][shake rate=20 level=6]always behind[/shake][/color].",
		"speaker": &"NPC1",
		"reading_time": 2.5,
		"wait_time": 3.0,
		"face": &"smug_3",
		"face_time": 3.0,
	},
	# An NPC teaches pointing. Gameplay replaces the speaker with a pointing NPC.
	# The line ends early when the player points at anyone.
	&"PointTutorial": {
		"text": "Hey, new kid! Point at this [color=#ff5555][shake rate=20 level=6]loser[/shake][/color] by [pulse freq=2.0 color=#ffffff40]left clicking[/pulse] on them.",
		"speaker": &"NPC2",
		"reading_time": 4.0,
		"face": &"smug_2",
		"face_time": 2.5,
	},
	# Then Friend says what else you can do.
	&"StandTutorial": {
		"text": "...You could [u]stand up[/u] for them. Or just stay quiet.",
		"speaker": &"Friend1",
		"reading_time": 3.5,
		"face": &"sad_level_1",
	},
	# The Leader names the pressure. After this line the ring starts to close.
	&"Pakikisama": {
		"text": "Come on. Point with [u]US[/u].",
		"speaker": &"Leader",
		"reading_time": 2.5,
		"wait_time": 3.0,
		"face": &"smug",
		"face_time": 2.5,
	},
	&"PointThemOut": {
		"text": "Hey! You're pointing at the [u]wrong person[/u]!",
		"speaker": &"Leader",
		"reading_time": 5.5,
		"wait_time": 5.5,
		"face": &"grumpy",
	},
	# Pressure lines play one by one while the ring closes.
	# Gameplay replaces the speaker with the NPC who turns on the player.
	&"Pressure1": {
		"text": "Ano na? Come on.",
		"speaker": &"NPC1",
		"reading_time": 2.0,
		"face": &"grumpy",
		"face_time": 2.0,
	},
	&"Pressure2": {
		"text": "[u]Everyone's[/u] doing it.",
		"speaker": &"NPC2",
		"reading_time": 2.0,
		"face": &"angry",
		"face_time": 2.0,
	},
	&"Pressure3": {
		"text": "...Unless you're also a [color=#ff5555][shake rate=20 level=6]loser[/shake][/color]?",
		"speaker": &"NPC4",
		"reading_time": 2.5,
		"face": &"smug_2",
		"face_time": 2.5,
	},
	# The player pointed at the odd one out.
	&"GaveInLeader": {
		"text": "Good. Now you're [u]one of us[/u].",
		"speaker": &"Leader",
		"reading_time": 2.5,
		"wait_time": 3.0,
		"face": &"smug_3",
		"face_time": 2.5,
	},
	&"GaveInFriend": {
		"text": "...I don't know how to feel about this.",
		"speaker": &"Friend1",
		"reading_time": 4.0,
		"wait_time": 4.5,
		"face": &"hurt",
	},
	# Used instead when nobody ever pointed at the player.
	&"GaveInFriendNeverPointedAt": {
		"text": "...Imagine if that was [u]you[/u].",
		"speaker": &"Friend1",
		"reading_time": 4.0,
		"wait_time": 4.5,
		"face": &"sighing",
	},
	# The player stood up for them.
	# The player speaks up first, then Friend follows their lead.
	&"HeldOutPlayer": {
		"text": "I'm [u]not[/u] pointing at them.",
		"speaker": &"Player1",
		"reading_time": 2.5,
		"wait_time": 3.0,
	},
	&"HeldOutFriend": {
		"text": "Then I [u]won't[/u] either.",
		"speaker": &"Friend1",
		"reading_time": 4.0,
		"wait_time": 4.5,
		"face": &"sad_level_1",
		"face_time": 3.0,
	},
	&"HeldOutHook": {
		"text": "Didn't point, huh? You're [u]not one of us[/u], [color=#ff5555][shake rate=20 level=6]loser[/shake][/color]!",
		"speaker": &"Leader",
		"reading_time": 3.0,
		"wait_time": 3.5,
		"face": &"angry",
	},

	# The player stayed quiet, so the group pushes them out anyway.
	&"QuietLeader": {
		"text": "No answer? Fine. We'll do it [u]without you[/u].",
		"speaker": &"Leader",
		"reading_time": 2.5,
		"wait_time": 3.0,
		"face": &"smug",
		"face_time": 2.5,
	},
	# Gameplay replaces the speaker with the odd one out.
	&"QuietOdd": {
		"text": "...You [u]saw[/u]. And you said nothing.",
		"speaker": &"NPC3",
		"reading_time": 3.5,
		"wait_time": 4.0,
	},
	&"QuietFriend": {
		"text": "...I didn't say anything either.",
		"speaker": &"Friend1",
		"reading_time": 3.0,
		"wait_time": 3.5,
	},

	# --- Chapter 3: Follow My Lead ---
	&"ChapterThreeIntro": {
		"text": "Again. And this time, nobody falls behind.",
		"speaker": &"Leader",
		"reading_time": 3.0,
		"wait_time": 3.0,
	},
	# Round 1: Friend messes up, but nobody points yet.
	&"C3Worried": {
		"text": "...I can't keep up.",
		"speaker": &"Friend1",
		"reading_time": 2.5,
		"wait_time": 3.0,
		"face": &"scared",
	},
	&"C3FollowMyLead": {
		"text": "It's okay. Just [u]follow my lead[/u].",
		"speaker": &"Player1",
		"reading_time": 3.0,
		"wait_time": 3.0,
	},
	&"C3FriendAgrees": {
		"text": "...Okay. I'll follow you.",
		"speaker": &"Friend1",
		"reading_time": 2.5,
		"wait_time": 2.5,
	},
	# Friend teaches the move with two keys (A + D).
	&"C3OurMove": {
		"text": "We have [u]our own move[/u], remember? Both hands at once!",
		"speaker": &"Friend1",
		"reading_time": 3.0,
		"face": &"cheery",
	},
	# Help round: the group heckles while the player leads. Gameplay picks the speaker.
	&"C3Heckle": {
		"text": "[color=#ff5555][shake rate=20 level=6]Give up on them.[/shake][/color]",
		"speaker": &"NPC1",
		"reading_time": 2.0,
		"face": &"smug_2",
		"face_time": 2.0,
	},
	&"C3Again": {
		"text": "Okay lang. I'm with you.",
		"speaker": &"Friend1",
		"reading_time": 2.5,
		"wait_time": 3.0,
	},
	# The group wants the player to point at Friend. After this line the ring starts to close.
	&"C3PointAtFriend": {
		"text": "Your friend can't keep up. [color=#ff5555][shake rate=20 level=6]Point at them.[/shake][/color]",
		"speaker": &"Leader",
		"reading_time": 3.0,
		"wait_time": 3.5,
		"face": &"smug",
		"face_time": 3.0,
	},
	# The player stood up for Friend and everyone is pointing at them: they ask for one last try.
	&"C3OneMoreChance": {
		"text": "Give them [u]one more chance[/u].",
		"speaker": &"Player1",
		"reading_time": 2.5,
		"wait_time": 3.0,
	},
	&"C3LastChance": {
		"text": "[color=#ff5555][shake rate=20 level=6]One.[/shake][/color] More.",
		"speaker": &"Leader",
		"reading_time": 2.0,
		"wait_time": 2.5,
		"face": &"skeptical",
		"face_time": 2.0,
	},
	# The last chance failed too: Game Over.
	&"C3SingledOutForFriend": {
		"text": "You stood by them... and now [color=#ff5555][shake rate=20 level=6]you're[/shake][/color] the one outside.",
		"speaker": &"Leader",
		"reading_time": 3.5,
		"wait_time": 4.0,
		"face": &"smug_3",
		"face_time": 3.5,
	},
	# The player stood up for Friend again: another help round.
	&"C3StillWithMe": {
		"text": "...You're [u]still with me[/u]?",
		"face": &"lonely",
		"speaker": &"Friend1",
		"reading_time": 2.5,
		"wait_time": 3.0,
	},
	# The player stayed quiet. Friend says the first line if you also stayed quiet in Chapter 2.
	&"C3FriendQuietAgain": {
		"text": "...You're doing it [u]again[/u].",
		"speaker": &"Friend1",
		"reading_time": 3.0,
		"wait_time": 3.5,
	},
	&"C3FriendQuiet": {
		"text": "...Say something. [u]Please[/u].",
		"speaker": &"Friend1",
		"reading_time": 3.0,
		"wait_time": 3.5,
	},
	&"C3QuietLeader": {
		"text": "Nobody? Then it's decided.",
		"speaker": &"Leader",
		"reading_time": 2.5,
		"wait_time": 3.0,
		"face": &"smug_2",
		"face_time": 2.5,
	},
	# The player pointed at Friend.
	&"C3GaveInLeader": {
		"text": "See? That wasn't so hard.",
		"speaker": &"Leader",
		"reading_time": 2.5,
		"wait_time": 3.0,
		"face": &"smug_2",
		"face_time": 2.5,
	},
	&"C3FriendBetrayed": {
		"text": "...I thought you were [u]with me[/u].",
		"speaker": &"Friend1",
		"reading_time": 3.5,
		"wait_time": 4.0,
		"face": &"heartbroken",
	},
	# Help round cleared.
	&"C3Thanks": {
		"text": "...I did it. Thanks for [u]not leaving me behind[/u].",
		"speaker": &"Friend1",
		"reading_time": 3.0,
		"wait_time": 3.5,
		"face": &"cheery",
		"face_time": 3.0,
	},
	&"C3GroupSoftens": {
		"text": "...Huh. They kept up.",
		"face": &"sulking",
		"speaker": &"NPC1",
		"reading_time": 2.5,
		"wait_time": 3.0,
	},
	&"C3LeaderReconsiders": {
		"text": "Fine. Everyone, [wave amp=30 freq=5]together[/wave].",
		"speaker": &"Leader",
		"reading_time": 3.0,
		"wait_time": 3.5,
	},

	# --- Chapter 4: One of Us ---
	&"ChapterFourIntro": {
		"text": "Last one. Let's finish this together.",
		"speaker": &"Leader",
		"reading_time": 3.0,
		"wait_time": 3.0,
	},
	# Path A: Friend is with you.
	&"C4Remember": {
		"text": "...Remember when [u]I[/u] couldn't keep up?",
		"face": &"silly",
		"speaker": &"Friend1",
		"reading_time": 3.0,
		"wait_time": 3.5,
	},
	# The player answers Friend, and the Leader realizes what he's been doing.
	&"C4PlayerHelp": {
		"text": "Yeah. With a little help, [u]nothing's impossible[/u].",
		"speaker": &"Player1",
		"reading_time": 3.0,
		"wait_time": 3.5,
	},
	&"C4LeaderRealizes": {
		"text": "...You're right. Maybe a mistake isn't something to [u]point at[/u].",
		"speaker": &"Leader",
		"reading_time": 3.5,
		"wait_time": 4.0,
	},
	&"C4LeaderFollowMyLead": {
		"text": "...It's okay. Just [u]follow my lead[/u].",
		"speaker": &"Leader",
		"reading_time": 3.0,
		"wait_time": 3.5,
	},
	&"C4Together": {
		"text": "Everyone. [wave amp=30 freq=5]Sabay-sabay.[/wave]",
		"speaker": &"Leader",
		"reading_time": 2.5,
		"wait_time": 2.5,
	},
	&"C4Again": {
		"text": "Again. Nobody gets left behind.",
		"speaker": &"Leader",
		"reading_time": 2.5,
		"wait_time": 3.0,
	},
	&"C4EndingTogether": {
		"text": "See? There's room for [wave amp=30 freq=5]everyone[/wave].",
		"speaker": &"Friend1",
		"reading_time": 3.0,
		"wait_time": 3.5,
		"face": &"cheery",
		"face_time": 3.0,
	},
	# The group photo at each ending.
	&"C4PhotoTogether": {
		"text": "Everyone fits in the picture this time.",
		"speaker": &"Friend1",
		"reading_time": 3.0,
		"wait_time": 1.0,
		"face": &"cheery",
		"face_time": 3.0,
	},
	# Path B: Friend is gone.
	&"C4YouKnow": {
		"text": "You know what to do.",
		"speaker": &"Leader",
		"reading_time": 2.5,
		"wait_time": 1.0,
		"face": &"smug_3",
		"face_time": 2.5,
	},
	&"C4OneOfUsNow": {
		"text": "See? You're [color=#a45aef]one of us[/color] now.",
		"speaker": &"Leader",
		"reading_time": 3.0,
		"wait_time": 3.5,
		"face": &"smug",
		"face_time": 3.0,
	},
	&"C4NotOneOfUs": {
		"text": "Then you're [color=#ff5555][shake rate=20 level=6]not one of us[/shake][/color].",
		"speaker": &"Leader",
		"reading_time": 3.0,
		"wait_time": 3.5,
		"face": &"grumpy",
		"face_time": 3.0,
	},
	# The player stayed quiet.
	&"C4QuietLeader": {
		"text": "You won't point. But you won't [u]stop us[/u] either.",
		"speaker": &"Leader",
		"reading_time": 3.0,
		"wait_time": 3.5,
		"face": &"smug_2",
		"face_time": 3.0,
	},
	&"C4PhotoOneOfUs": {
		"text": "Smile. It's just [color=#a45aef]us[/color] now.",
		"speaker": &"Leader",
		"reading_time": 3.0,
		"wait_time": 1.0,
		"face": &"smug_3",
		"face_time": 3.0,
	},
	&"C4PhotoAlone": {
		"text": "Everyone squeeze in. [color=#ff5555]Not you.[/color]",
		"speaker": &"Leader",
		"reading_time": 3.0,
		"wait_time": 1.0,
		"face": &"smug",
		"face_time": 3.0,
	},
	&"C4PhotoBystander": {
		"text": "Smile! [u]Everyone's[/u] here.",
		"speaker": &"Leader",
		"reading_time": 3.0,
		"wait_time": 1.0,
		"face": &"smug_3",
		"face_time": 3.0,
	},
	# Reflection screen text, one per ending. Only "text" is used.
	&"ReflectionTogether": {
		"text": "One person who stays changes what the group does next.",
		"speaker": &"Leader",
		"reading_time": 1.0,
	},
	&"ReflectionOneOfUs": {
		"text": "Belonging shouldn't cost you who you are.",
		"speaker": &"Leader",
		"reading_time": 1.0,
	},
	&"ReflectionAlone": {
		"text": "Standing up is harder alone. It's never too late to stand with someone.",
		"speaker": &"Leader",
		"reading_time": 1.0,
	},
	&"ReflectionBystander": {
		"text": "Staying quiet kept you safe. It didn't keep them safe.",
		"speaker": &"Leader",
		"reading_time": 1.0,
	},
}


# What the people on the endings page tell you: the ending's name, what happened, and what it teaches.
var endings: Dictionary = {
	"together": {
		"title": "Together",
		"note": "Everyone stayed at the table.",
		"lesson": "When someone falls behind, go back for them. There is room for everyone.",
	},
	"one_of_us": {
		"title": "One of Us",
		"note": "You pointed, and put on the mask.",
		"lesson": "Fitting in feels safe. It should never cost someone else their seat.",
	},
	"alone": {
		"title": "Alone",
		"note": "You stood up with nobody beside you.",
		"lesson": "Being kind can be hard alone. Stand up early, while your friend is still there.",
	},
	"bystander": {
		"title": "Bystander",
		"note": "You kept your seat and said nothing.",
		"lesson": "Staying quiet is a choice too. One kind word can change a table.",
	},
}
var ending_unknown: String = "You have not found this ending yet."
# Added when someone was voted out on the way. %s is their name.
var ending_voted_out: String = "%s was voted out."


func get_message(line_name: StringName) -> Dictionary:
	return messages.get(line_name, {})
