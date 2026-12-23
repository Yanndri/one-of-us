extends Panel

# A photo of you and somebody you sat with: big when it is taken in the break, and small in the GALLERY on the
# menu. Without a photo it stays empty, with a "?".

# Whose photo this is in the album: a name from the talks in messages.gd.
@export var person: String = ""
# What is written under a photo you don't have yet.
@export var missing_words: String = "?"

@onready var picture: TextureRect = $Picture
@onready var unknown: CanvasItem = $Unknown
@onready var caption: RichTextLabel = $Caption


# Shows the saved photo of this person.
func refresh() -> void:
	var photo := GlobalAudio.load_photo(person)
	show_photo(photo, person if photo != null else missing_words)


func show_photo(photo: Texture2D, words: String) -> void:
	picture.texture = photo
	unknown.visible = photo == null
	caption.text = words
