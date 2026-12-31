class_name Stakes
extends RefCounted
## Small English-language guardrail for private games among friends.
## The host repeats every check. Never treat a word filter as consent.

const MAX_CHARS := 160
const MAX_WORDS := 39
const CLEANER := "Easy there. Pick a cleaner dare."
const BLOCKED := [
	"fuck", "fucks", "fucking", "fucker", "motherfucker", "shit", "bullshit", "bitch",
	"cunt", "dick", "cock", "pussy", "asshole", "rape", "raping", "porn", "porno",
	"nude", "nudes", "naked", "blowjob", "handjob", "orgasm", "sex", "sext", "anal",
	"penis", "vagina", "tits", "cum", "masturbate", "suicide", "kys", "kill", "stab",
	"choke", "heroin", "cocaine", "steal", "nigger", "faggot", "fck", "sht", "cnt",
	"fucked", "bitches", "shitty", "pornography", "sexting", "dildo"
]
const PATTERNS := [
	"cut yourself", "hurt yourself", "harm yourself", "set fire", "jump off", "drink bleach",
	"self harm", "take drugs", "send pics", "strip naked", "blow job", "hand job"
]


static func clean(text: String) -> String:
	var out := ""
	for letter in text.strip_edges():
		var point := letter.unicode_at(0)
		if point < 32 or point == 127:
			out += " "
		elif point not in [0xad, 0xfeff] and not (point >= 0x200b and point <= 0x200f) \
				and not (point >= 0x202a and point <= 0x202e) and not (point >= 0x2060 and point <= 0x206f):
			out += letter
	return " ".join(out.split(" ", false))


static func _blocked(raw: String) -> bool:
	var value := raw.to_lower()
	var substitutions := {"0":"o", "1":"i", "3":"e", "4":"a", "5":"s", "7":"t", "@":"a", "$":"s"}
	# Exclamation marks inside a word can stand in for an i. Keep punctuation
	# at its edges as a delimiter so repeated bangs cannot hide a word.
	if "!" in value:
		value = RegEx.create_from_string("(?<=[a-z])!(?=[a-z])").sub(value,"i",true)
	for key: String in substitutions:
		value = value.replace(key, substitutions[key])
	var words := ""
	var joined := ""
	var last := ""
	var runs := 0
	for c in value:
		if c >= "a" and c <= "z":
			runs = runs + 1 if c == last else 1
			last = c
			if runs <= 2:
				words += c
				joined += c
		else:
			runs = 0
			words += " "
			if c == " ":
				joined += " "
	var tokens := words.split(" ", false)
	var combined := ""
	for token in Array(tokens) + Array(joined.split(" ", false)):
		if token in BLOCKED:
			return true
		if token.replace("uu","u").replace("ii","i").replace("cc","c").replace("kk","k").replace("xx","x") in BLOCKED:
			return true
	for token in tokens:
		if token.length() == 1:
			combined += token
		else:
			if combined in BLOCKED:
				return true
			combined = ""
	if combined in BLOCKED:
		return true
	var plain := " " + " ".join(tokens) + " "
	for phrase in PATTERNS:
		if plain.contains(" " + phrase + " "):
			return true
	return false


static func check(text: String) -> String:
	var line := clean(text)
	var words := line.split(" ", false).size()
	if line.length() > MAX_CHARS or words > MAX_WORDS:
		return "Up to 39 words and 160 characters."
	if "://" in line or "www." in line.to_lower() or _blocked(line):
		return CLEANER
	if line.length() < 3 or words < 2:
		return "Write a short dare first."
	return ""


static func name_error(text: String) -> String:
	var nick := clean(text)
	if nick.length() < 1 or nick.length() > 10:
		return "Use a name up to 10 letters."
	for c in nick.to_lower():
		if not (c >= "a" and c <= "z") and not c.is_valid_int() and c not in [" ", "-", "_"]:
			return "Use letters A–Z or numbers."
	if _blocked(nick):
		return "Pick a different name."
	return ""
