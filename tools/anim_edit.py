# Small helpers to read and rewrite AnimationPlayer tracks inside a .tscn file.
import re


def get_anim(text, anim_id):
	i = text.index('[sub_resource type="Animation" id="%s"]' % anim_id)
	j = text.index('\n[', i + 5)
	return i, j, text[i:j]


def fmt(value):
	if isinstance(value, bool):
		return "true" if value else "false"
	if isinstance(value, str):
		return '"%s"' % value
	if isinstance(value, tuple):
		return "Vector2(%s, %s)" % (fmt(value[0]), fmt(value[1]))
	if isinstance(value, float) and value.is_integer():
		return str(int(value))
	return repr(value)


def set_track(anim, path, keys):
	# keys: list of (time, value). Rewrites times, transitions and values of the track at path.
	m = re.search(r'tracks/(\d+)/path = NodePath\("%s"\)' % re.escape(path), anim)
	assert m, "no track " + path
	n = m.group(1)
	k = re.search(r'(tracks/%s/keys = \{\n"times": PackedFloat32Array\()[^)]*(\),\n"transitions": PackedFloat32Array\()[^)]*(\),\n"update": \d,\n"values": )\[.*?\]\n\}' % n, anim, re.S)
	assert k, "no keys for " + path
	times = ", ".join(fmt(float(t)) for t, _ in keys)
	trans = ", ".join("1" for _ in keys)
	values = "[" + ", ".join(fmt(v) for _, v in keys) + "]"
	return anim[:k.start()] + k.group(1) + times + k.group(2) + trans + k.group(3) + values + "\n}" + anim[k.end():]
