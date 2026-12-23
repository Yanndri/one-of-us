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
# Text can use BBCode: [u]underline[/u], [color=red]red[/color], [wave]wave[/wave], [shake]shake[/shake].
# [name] is the name the player typed on the YOU page. [them] is whoever the group picks on in Chapter 2.
# The Break time talks are further down, under "talks".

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

	# --- Break time (after Chapter 1 and after Chapter 2) ---
	&"BreakStart": {
		"text": "Break. [u]Five minutes[/u].",
		"speaker": &"Leader",
		"reading_time": 2.0,
		"face": &"bored",
	},
	&"BreakStartAgain": {
		"text": "Another break. Don't get used to it.",
		"speaker": &"Leader",
		"reading_time": 2.5,
		"face": &"sighing",
	},
	&"BreakOver": {
		"text": "Break's over. Back to your seats.",
		"speaker": &"Leader",
		"reading_time": 2.0,
		"face": &"grumpy",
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
	# Only when the odd one out is the person you sat with in the first break. It is a thought.
	&"ThatIsThem": {
		"text": "That's [them]. We just sat together.",
		"speaker": &"Player1",
		"reading_time": 2.5,
	},
	# An NPC teaches pointing. Gameplay replaces the speaker with one of the group.
	&"PointTutorial": {
		"text": "Hey, new kid! Point at this [color=#ff5555][shake rate=20 level=6]loser[/shake][/color]. [pulse freq=2.0 color=#ffffff40]Hold left click[/pulse] on them.",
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
	# The player pointed at somebody who has nothing to do with it.
	&"PointThemOut": {
		"text": "Hey! You're pointing at the [u]wrong person[/u]!",
		"speaker": &"Leader",
		"reading_time": 2.5,
		"face": &"grumpy",
	},
	# Pressure lines play one by one while the ring closes and everyone only watches you.
	# Gameplay replaces the speaker with somebody from the group.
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

	# The player pointed at Friend instead.
	&"PointedAtFriend": {
		"text": "...[u]Me?[/u]",
		"speaker": &"Friend1",
		"reading_time": 2.5,
		"wait_time": 3.0,
		"face": &"scared",
	},
	&"PointedAtFriendLeader": {
		"text": "Your own friend? Ha! Even [u]better[/u].",
		"speaker": &"Leader",
		"reading_time": 2.5,
		"wait_time": 3.0,
		"face": &"smug_3",
	},
	# Gameplay replaces the speaker with the odd one out.
	&"PointedAtFriendOdd": {
		"text": "...I thought it was going to be me.",
		"speaker": &"NPC3",
		"reading_time": 2.5,
		"wait_time": 3.0,
		"face": &"guilty",
	},
	# The player pointed at the Leader. Everyone copied, and now they are all pointing at him.
	&"PointedAtLeader": {
		"text": "...[u]Me?[/u]",
		"speaker": &"Leader",
		"reading_time": 1.8,
		"face": &"skeptical",
	},
	&"LeaderLaughs": {
		"text": "[wave amp=30 freq=5]Hahaha![/wave] Cute. [u]Very[/u] cute.",
		"speaker": &"Leader",
		"reading_time": 2.5,
		"face": &"smug_2",
	},
	&"LeaderPointsBack": {
		"text": "Now we [u]all[/u] know who to point at.",
		"speaker": &"Leader",
		"reading_time": 2.5,
		"face": &"smug_3",
	},
	&"PointedAtLeaderFriend": {
		"text": "That was so brave! ...And SO scary!",
		"speaker": &"Friend1",
		"reading_time": 3.0,
		"face": &"starstruck",
	},
	# The player pointed at themselves.
	&"ItWasMe": {
		"text": "It was [u]me[/u].",
		"speaker": &"Player1",
		"reading_time": 2.5,
	},
	&"ItWasMeLeader": {
		"text": "...You? Fine. Then it's [u]you[/u].",
		"speaker": &"Leader",
		"reading_time": 2.5,
		"face": &"skeptical",
	},
	# Gameplay replaces the speaker with the person you kept safe.
	&"ItWasMeOdd": {
		"text": "...But it [u]wasn't[/u] you.",
		"speaker": &"NPC3",
		"reading_time": 2.5,
		"face": &"puppy",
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
	# You stood up, and somebody stood up with you (the person from the second break).
	&"C4NotJustMe": {
		"text": "See? It's [u]not just me[/u] anymore.",
		"speaker": &"Player1",
		"face": &"smile",
		"reading_time": 2.5,
		"wait_time": 3.0,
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


# --- Break time ---
# What the people you can sit with say, in the breaks after Chapter 1 and Chapter 2.
# In a talk:
#   them   they say it. Add a face with "face", like in the messages above.
#   you    you say it.
#   think  only you can hear it. It shows in a cloud.
#   pick   after they said their line you choose one of the answers: "you" is what you say, and
#          "them" is what they say back.
# The parts:
#   first            what they say when you point at them, before the question.
#   first_again      the same, in the second break, when you already sat with them.
#   first_hurt       only for Friend: you pointed at them in Chapter 2.
#   later            you pressed Maybe later.
#   talk             the talk, the first time you sit with them.
#   again            the talk when you come back to them in the second break. Here they tell you their "why".
#   handshake        just before you make your handshake, and handshake_again before you do it again.
#   late_at_first    true: they are too slow the first time you do it together, and get it the second time.
#   after            the last thing they say, and after_again the second time.
#   break_two        in the second break they start with this. It depends on what you did in Chapter 2:
#                    stand, point, quiet or friend (you pointed at Friend). The ones with _me are for the
#                    person the group was picking on.
#   stands_with_you  Chapter 4: you stood up alone, and they stand up too.
#   with_you         Chapter 4: Friend is still with you, and they do your handshake.
var talks: Dictionary = {
	# Tired, and wants to be left alone.
	"Migs": {
		"listens": &"bored", "listens_again": &"relaxed",
		"first": {"them": "What do you want?", "face": &"bored"},
		"first_again": {"them": "You again.", "face": &"bored"},
		"later": {"them": "Good.", "face": &"relaxed"},
		"talk": [
			{"them": "You're still here.", "face": &"grumpy"},
			{"think": "Does Migs ever not look tired?"},
			{"them": "I'm not good at talking. Or mornings. Or afternoons.", "face": &"bored"},
			{"you": "What are you good at?"},
			{"them": "Sitting. I'm really good at sitting.", "face": &"relaxed", "pick": [
				{"you": "Then let's just sit.", "them": "...Finally. Someone gets it.", "face": &"content"},
				{"you": "That's not a talent.", "them": "It is if you do it long enough.", "face": &"smirk"},
			]},
			{"think": "Was that a joke? I think that was a joke."},
			{"them": "The others are so loud. You're okay. You're not loud.", "face": &"sighing", "pick": [
				{"you": "I can be loud if you want.", "them": "Please don't.", "face": &"skeptical"},
				{"you": "Quiet is nice.", "them": "...Yeah. It is.", "face": &"content"},
			]},
		],
		"handshake": {"them": "A handshake? ...Fine. Three moves. That's it.", "face": &"sighing"},
		"late_at_first": true,
		"after": {"them": "...Okay. That wasn't terrible.", "face": &"relaxed"},
		"break_two": {
			"stand": {"them": "You stood up for [them]. ...Huh. Nobody does that here.", "face": &"skeptical"},
			"point": {"them": "You pointed at [them]. ...So did I.", "face": &"ashamed"},
			"quiet": {"them": "You didn't say anything. ...Me neither.", "face": &"sighing"},
			"friend": {"them": "You pointed at Friend. ...That's cold.", "face": &"skeptical"},
			"stand_me": {"them": "You stood up for me. ...Why?", "face": &"skeptical"},
			"friend_me": {"them": "You pointed at Friend. Not at me. ...I don't know if I should say thanks.", "face": &"guilty"},
		},
		"again": [
			{"them": "Someone used to sit there, you know.", "face": &"lonely"},
			{"think": "Migs is looking at my seat."},
			{"them": "They were slow. Like me. Everybody pointed.", "face": &"guilty"},
			{"them": "I didn't say anything.", "face": &"ashamed", "pick": [
				{"you": "That wasn't your fault.", "them": "Maybe. But I could have said something.", "face": &"sighing"},
				{"you": "Would you say something now?", "them": "...Ask me again when it matters.", "face": &"lonely"},
			]},
			{"you": "Thanks for telling me."},
			{"them": "I'm not a good friend, you know. I'm barely awake.", "face": &"bored", "pick": [
				{"you": "You're here now.", "them": "...Yeah. I am.", "face": &"content"},
				{"you": "Being awake is overrated.", "them": "See? You understand me.", "face": &"smirk"},
			]},
		],
		"handshake_again": {"them": "Our handshake. I practiced. ...Once.", "face": &"smirk"},
		"after_again": {"them": "Okay, [name]. Come back when you're tired.", "face": &"relaxed"},
		"stands_with_you": {"them": "...Okay. This time I'm [u]saying something[/u].", "face": &"angry"},
		"with_you": {"them": "...Our handshake. Go.", "face": &"smirk"},
	},
	# Snobby, and cares about looking cool.
	"Tin": {
		"listens": &"smug_2", "listens_again": &"smirk",
		"first": {"them": "Huh, who are you again?", "face": &"skeptical"},
		"first_again": {"them": "Oh, it's you. Fine.", "face": &"smug_2"},
		"later": {"them": "Your loss.", "face": &"smug_3"},
		"talk": [
			{"them": "Oh, right. The new kid. Love the... effort.", "face": &"smug_3"},
			{"think": "I think that was an insult."},
			{"them": "Not so close. This is my good side.", "face": &"smug_2"},
			{"you": "Which side is the good one?"},
			{"them": "Both. Obviously.", "face": &"smug_3", "pick": [
				{"you": "You do look cool.", "them": "I know. ...But thank you.", "face": &"cheery"},
				{"you": "Even when you're mean?", "them": "...Ha. Okay. That was a little funny.", "face": &"smirk"},
			]},
			{"think": "Tin just checked a tiny mirror. Twice."},
			{"them": "Everyone here tries so hard. It's embarrassing.", "face": &"smug_2", "pick": [
				{"you": "I'm trying hard too.", "them": "I noticed. It's not the worst look on you.", "face": &"smirk"},
				{"you": "I'm just sitting here.", "them": "Finally. Somebody with style.", "face": &"cheery"},
			]},
		],
		"handshake": {"them": "Fine. But make it look GOOD.", "face": &"smug_2"},
		"after": {"them": "Cool, that was kind of cute, [name].", "face": &"smirk"},
		"break_two": {
			"stand": {"them": "You stood up for [them]? Bold. I respect bold.", "face": &"smirk"},
			"point": {"them": "Well. [them] is out. ...I'm not thinking about it.", "face": &"skeptical"},
			"quiet": {"them": "You froze back there. It happens. To other people.", "face": &"smug_3"},
			"friend": {"them": "You pointed at Friend? Wow. Savage.", "face": &"skeptical"},
			"stand_me": {"them": "You stood up for me. ...Don't expect me to cry about it.", "face": &"teary"},
			"friend_me": {"them": "You pointed at Friend, not me. I'm not saying thanks. ...Thanks.", "face": &"guilty"},
		},
		"again": [
			{"them": "They laughed at me once.", "face": &"lonely"},
			{"you": "What did they laugh at?"},
			{"them": "My voice. My shoes. Everything.", "face": &"hurt"},
			{"them": "So now I laugh first.", "face": &"smirk", "pick": [
				{"you": "That sounds lonely.", "them": "...It works.", "face": &"lonely"},
				{"you": "You don't have to laugh at me.", "them": "I know. You're weirdly hard to laugh at.", "face": &"content"},
			]},
			{"think": "Tin put the tiny mirror away."},
			{"them": "If you tell anyone, I'll say you made it up. And I'll look great saying it.", "face": &"smug_2", "pick": [
				{"you": "I like your voice.", "them": "...Obviously. Everyone should.", "face": &"cheery"},
				{"you": "It was their loss.", "them": "Hey. That's my line.", "face": &"grin"},
			]},
		],
		"handshake_again": {"them": "Our handshake. And this time, perfect.", "face": &"smug_2"},
		"after_again": {"them": "You're alright, [name]. Don't tell anyone I said that.", "face": &"smirk"},
		"stands_with_you": {"them": "Nobody laughs at [name]. That's [u]my[/u] job. And I quit.", "face": &"angry"},
		"with_you": {"them": "Quick. Our handshake. While everyone is looking.", "face": &"smug_2"},
	},
	# Dramatic, and blames everything on a shadow.
	"Bea": {
		"listens": &"skeptical", "listens_again": &"default",
		"first": {"them": "Stop. My shadow doesn't like strangers.", "face": &"skeptical"},
		"first_again": {"them": "My shadow said you'd come back.", "face": &"smug_2"},
		"later": {"them": "The shadow saw that.", "face": &"skeptical"},
		"talk": [
			{"them": "It says you smell like a new person.", "face": &"skeptical"},
			{"think": "It's just a normal shadow. I think."},
			{"them": "It can hear you thinking.", "face": &"smug_2"},
			{"you": "...Sorry, shadow."},
			{"them": "It forgives you. Ask it something. It's in a good mood.", "face": &"smirk", "pick": [
				{"you": "What does it think of Migs?", "them": "It says Migs needs a nap. It says that every day.", "face": &"grin"},
				{"you": "Does it have a name?", "them": "That's a secret. ...It's Boyet.", "face": &"silly"},
			]},
			{"them": "People laugh when I talk about my shadow. It remembers all of them.", "face": &"skeptical"},
			{"think": "That's a little scary. And a little sad."},
			{"them": "So. Are you going to laugh?", "face": &"skeptical", "pick": [
				{"you": "I won't laugh.", "them": "...My shadow is looking at you very closely. It believes you.", "face": &"content"},
				{"you": "Will it remember me too?", "them": "It already does.", "face": &"smug_2"},
			]},
		],
		"handshake": {"them": "A secret handshake? My shadow will learn it too.", "face": &"starstruck"},
		"after": {"them": "My shadow likes you. I'm only telling you what it said.", "face": &"content"},
		"break_two": {
			"stand": {"them": "My shadow saw you stand up for [them]. It's impressed. It never is.", "face": &"starstruck"},
			"point": {"them": "My shadow saw you point at [them]. It's writing that down.", "face": &"skeptical"},
			"quiet": {"them": "You said nothing. So did my shadow. We're not proud of it.", "face": &"guilty"},
			"friend": {"them": "You pointed at Friend. Even my shadow gasped.", "face": &"scared"},
			"stand_me": {"them": "You stood up for me. My shadow is very confused. ...So am I.", "face": &"puppy"},
			"friend_me": {"them": "You pointed at Friend, not me. My shadow says thank you. I say... nothing.", "face": &"guilty"},
		},
		"again": [
			{"them": "My shadow is quiet today.", "face": &"lonely"},
			{"think": "Bea isn't smiling. The shadow is just a shadow."},
			{"them": "If I'm strange on purpose, it doesn't hurt when they say it.", "face": &"lonely", "pick": [
				{"you": "You're not strange to me.", "them": "...My shadow is crying. No. It's dust. Shadow dust.", "face": &"teary"},
				{"you": "I like strange.", "them": "Then you're in the right seat.", "face": &"cheery"},
			]},
			{"you": "Does your shadow know you told me?"},
			{"them": "It told me to.", "face": &"smirk"},
			{"them": "Don't tell the others. They think the shadow is the boss.", "face": &"skeptical", "pick": [
				{"you": "Who is the boss?", "them": "...Me. Most days.", "face": &"grin"},
				{"you": "Your secret is safe.", "them": "Good. My shadow is watching you keep it.", "face": &"smug_2"},
			]},
		],
		"handshake_again": {"them": "Our handshake. My shadow practiced all night.", "face": &"starstruck"},
		"after_again": {"them": "Come back any time. That's from me. Not the shadow.", "face": &"cheery"},
		"stands_with_you": {"them": "My shadow is standing up. ...Fine. [u]So am I.[/u]", "face": &"angry"},
		"with_you": {"them": "My shadow wants our handshake. Now.", "face": &"smug_2"},
	},
	# Very energetic. Nothing here talks about the past, so it never sounds like you grew up together.
	"Friend": {
		"listens": &"cheery", "listens_again": &"cheery",
		"first": {"them": "I've been waiting ALL round to talk to you!", "face": &"joyful"},
		"first_again": {"them": "You came back! Sit, sit, sit!", "face": &"joyful"},
		"first_hurt": {"them": "...Oh. Hi.", "face": &"lonely"},
		"later": {"them": "Aww. Okay! Next time!", "face": &"puppy"},
		"talk": [
			{"them": "Sit, sit, sit! Okay! Tell me everything!", "face": &"joyful"},
			{"you": "There isn't much to tell."},
			{"them": "Not true! You clapped ON the beat! Do you know how hard that is?", "face": &"starstruck"},
			{"think": "I've never met anyone this awake."},
			{"them": "I hit the table once. With my head. It was great!", "face": &"silly", "pick": [
				{"you": "Are you okay?!", "them": "Never better! I named the bump!", "face": &"grin"},
				{"you": "That does sound great.", "them": "RIGHT?!", "face": &"joyful"},
			]},
			{"them": "Your turn! Ask me anything! Quick!", "face": &"cheery", "pick": [
				{"you": "What's your favourite move?", "them": "ALL of them! But clap is winning today!", "face": &"joyful"},
				{"you": "Do you ever get tired?", "them": "Once! On a Tuesday! It was awful!", "face": &"silly"},
			]},
			{"think": "Talking to Friend is like running. But fun."},
		],
		"handshake": {"them": "We need a secret handshake! Make one up! I'll copy you!", "face": &"starstruck"},
		"after": {"them": "Ha! I knew you'd be fun, [name]!", "face": &"joyful"},
		"break_two": {
			"stand": {"them": "You stood up for [them]! I was about to do it too! I was SO close!", "face": &"joyful"},
			"point": {"them": "So... [them] is over there now. That's okay. It's okay. ...Is it okay?", "face": &"lonely"},
			"quiet": {"them": "We didn't say anything. I'm not thinking about it. ...I'm thinking about it.", "face": &"guilty"},
			"friend": {"them": "You pointed at me. ...It's fine! It's fine. We're fine. Right?", "face": &"lonely"},
		},
		"again": [
			{"them": "I told everyone you'd come back! Nobody asked! But I told them!", "face": &"joyful", "pick": [
				{"you": "Who did you tell?", "them": "The table! It's a very good listener!", "face": &"silly"},
				{"you": "That's very you.", "them": "Thank you! It IS!", "face": &"cheery"},
			]},
			{"you": "How are you always this loud?"},
			{"them": "...I'm loud so nobody notices when I can't keep up.", "face": &"lonely"},
			{"think": "That's the first quiet thing Friend ever said to me."},
			{"them": "Don't tell anyone! Or tell everyone! I can't decide!", "face": &"scared", "pick": [
				{"you": "If you fall behind, copy me.", "them": "Copy you? I'm SO good at copying!", "face": &"starstruck"},
				{"you": "You can be quiet with me.", "them": "...Okay. One second of quiet. ...Done! That was hard!", "face": &"content"},
			]},
			{"them": "Okay! Next round! You and me! Sabay-sabay!", "face": &"cheery"},
			{"you": "Sabay-sabay."},
		],
		"handshake_again": {"them": "Our handshake! I practiced SO much!", "face": &"joyful"},
		"after_again": {"them": "Okay okay okay! I'm ready now, [name]!", "face": &"cheery"},
		"with_you": {"them": "Handshake! Handshake! Handshake!", "face": &"joyful"},
	},
}
# The question after their first line, and its two buttons. %s is their name.
var break_question: String = "Hang out with %s?"
var break_answers: Array[String] = ["Sit down", "Maybe later"]
# What you think when you point at somebody you can't sit with, and at somebody who was pushed out.
var break_not_them: String = "Maybe another day. I should sit with someone I know a little."
var break_gone: String = "%s is too far away now."
# What you think when the second break starts and the one you sat with was pushed out.
var break_empty_seat: String = "%s's seat is empty."
# Under the photo: your name and theirs.
var photo_caption: String = "%s & %s"


func get_message(line_name: StringName) -> Dictionary:
	return messages.get(line_name, {})
