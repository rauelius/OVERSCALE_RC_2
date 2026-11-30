class_name SfxPath
extends RefCounted
## (Nov 29, Rauel Q35) The big sound loops moved from WAV to OGG (smaller
## files). Code that builds a sound's path from its name asks here: the OGG
## if there is one, else the WAV.

## `base`: the path without the extension, e.g. "res://assets/sfx/wind_loop".
static func of(base: String) -> String:
	if ResourceLoader.exists(base + ".ogg"):
		return base + ".ogg"
	return base + ".wav"


## A sound in res://assets/sfx/ by name ("wind_loop").
static func sfx(name: String) -> String:
	return of("res://assets/sfx/" + name)
