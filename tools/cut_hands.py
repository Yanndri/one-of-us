# Cuts Gemini hand sheets (hands in one row on white) into game hands that match the Kenney ones.
# Run from the project folder:  python tools/cut_hands.py
# Output: assets/hands/blue|purple|yellow/hand_<name>.png
# blue is matched to the Kenney blue hands; purple and yellow are made from blue the same way
# Kenney's own blue hands turn into its purple and yellow hands.
import os
import numpy as np
from PIL import Image

KENNEY = "assets/Kenney_Shapes/PNG/Default/"
OUT = "assets/hands/"
# Each sheet: file, then for each hand left to right: (name, height in pixels) or None to skip.
SHEETS = [
	("assets/hands/source/gemini_new_hands.png", [
		("finger_heart", 40), ("heart_half", 38), ("ok", 38), ("shaka", 38), ("crossed", 40)]),
	("assets/hands/source/gemini_in_between_hands.png", [
		("half_closed", 36), ("finger_heart_before", 38), None, None, ("two_up", 40), None, None,
		("thumb_half", 34), ("point_half", 38)]),
]
MAX_WIDTH = 46  # as wide as Kenney's clap hand; wider hands are shrunk to fit
KENNEY_POSES = ["open", "closed", "thumb", "point", "peace", "rock"]
COLOURS = {"purple": "purple_hand_%s.png", "yellow": "hand_yellow_%s.png"}


def remove_white(image):
	# Alpha from how far each pixel is from white, then undo the white blend on the edges.
	a = np.asarray(image.convert("RGB")).astype(float)
	darkness = 765.0 - a.sum(axis=2)
	alpha = np.clip(darkness / 260.0, 0.0, 1.0)
	safe = np.maximum(alpha, 1e-3)[..., None]
	colour = np.clip((a - 255.0 * (1.0 - alpha[..., None])) / safe, 0, 255)
	return colour, alpha


def split_columns(alpha, gap=15):
	cols = np.where((alpha > 0.1).any(axis=0))[0]
	groups, start, prev = [], cols[0], cols[0]
	for x in cols[1:]:
		if x - prev > gap:
			groups.append((start, prev))
			start = x
		prev = x
	groups.append((start, prev))
	return groups


def opaque_pixels(path):
	a = np.asarray(Image.open(path).convert("RGBA")).astype(float)
	return a[a[..., 3] > 250][:, :3]


def fit_linear(src, dst):
	# Per channel: dst = src * scale + offset, matching mean and spread.
	return [(dst[:, c].std() / max(src[:, c].std(), 1e-3), dst[:, c].mean(), src[:, c].mean()) for c in range(3)]


def apply_linear(rgb, fit):
	out = rgb.copy()
	for c, (scale, dst_mean, src_mean) in enumerate(fit):
		out[..., c] = (rgb[..., c] - src_mean) * scale + dst_mean
	return np.clip(out, 0, 255)


def colour_fit_between_kenney(colour_pattern):
	# Kenney's blue and coloured hands have the same shapes, so pixel pairs give the colour change.
	src, dst = [], []
	for pose in KENNEY_POSES:
		b = np.asarray(Image.open(KENNEY + "blue_hand_%s.png" % pose).convert("RGBA")).astype(float)
		o = np.asarray(Image.open(KENNEY + colour_pattern % pose).convert("RGBA")).astype(float)
		if b.shape != o.shape:
			continue
		m = (b[..., 3] > 250) & (o[..., 3] > 250)
		src.append(b[m][:, :3])
		dst.append(o[m][:, :3])
	src, dst = np.concatenate(src), np.concatenate(dst)
	fit = []
	for c in range(3):
		A = np.stack([src[:, 0], src[:, 1], src[:, 2], np.ones(len(src))], axis=1)
		coeffs, *_ = np.linalg.lstsq(A, dst[:, c], rcond=None)
		fit.append(coeffs)
	return fit


def apply_colour_fit(rgb, fit):
	flat = rgb.reshape(-1, 3)
	A = np.concatenate([flat, np.ones((len(flat), 1))], axis=1)
	out = np.stack([A @ fit[c] for c in range(3)], axis=1)
	return np.clip(out, 0, 255).reshape(rgb.shape)


def main():
	kenney_blue = np.concatenate([opaque_pixels(KENNEY + "blue_hand_%s.png" % p) for p in KENNEY_POSES])
	colour_fits = {name: colour_fit_between_kenney(pattern) for name, pattern in COLOURS.items()}
	for folder in ["blue"] + list(COLOURS):
		os.makedirs(OUT + folder, exist_ok=True)
	for sheet, names in SHEETS:
		colour, alpha = remove_white(Image.open(sheet))
		groups = split_columns(alpha)
		if len(groups) != len(names):
			print("%s: found %d hands, expected %d" % (sheet, len(groups), len(names)))
			continue
		for (x0, x1), entry in zip(groups, names):
			if entry is None:
				continue
			name, height = entry
			sub_alpha = alpha[:, x0:x1 + 1]
			rows = np.where((sub_alpha > 0.1).any(axis=1))[0]
			y0, y1 = rows[0], rows[-1]
			a = sub_alpha[y0:y1 + 1]
			rgb = colour[y0:y1 + 1, x0:x1 + 1]
			# Match the hand's blue to the Kenney blue.
			solid = a > 0.98
			fit = fit_linear(rgb[solid], kenney_blue)
			rgb = apply_linear(rgb, fit)
			scale = height / a.shape[0]
			if a.shape[1] * scale > MAX_WIDTH:
				scale = MAX_WIDTH / a.shape[1]
			size = (max(1, round(a.shape[1] * scale)), max(1, round(a.shape[0] * scale)))
			for folder in ["blue"] + list(COLOURS):
				tinted = rgb if folder == "blue" else apply_colour_fit(rgb, colour_fits[folder])
				# Resize with premultiplied colour so the edges don't get a dark or white rim.
				pre = np.concatenate([tinted * a[..., None], a[..., None] * 255.0], axis=2)
				channels = [np.asarray(Image.fromarray(pre[..., c].astype(np.float32), mode="F").resize(size, Image.LANCZOS)) for c in range(4)]
				out_a = np.clip(channels[3], 0, 255)
				safe = np.maximum(out_a / 255.0, 1e-3)
				out_rgb = [np.clip(channels[c] / safe, 0, 255) for c in range(3)]
				image = np.stack(out_rgb + [out_a], axis=2).astype(np.uint8)
				Image.fromarray(image, "RGBA").save(OUT + "%s/hand_%s.png" % (folder, name))
			print(name, size)


if __name__ == "__main__":
	main()
