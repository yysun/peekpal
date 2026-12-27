# How Plane flies and sounds. Music follows active turns separately.
extends RefCounted
enum { IDLE, WORK, SHOW, FLY }
# speed: along the route, slow enough that a country takes a while to cross. engine: the throttle, from 0 to 1.
# propeller: radians per second.
const ALL := [
	{"speed": 0.8, "engine": 0.13, "propeller": 12.0}, # Nothing is running.
	{"speed": 6.2, "engine": 1.0, "propeller": 31.0}, # A turn runs, or the planes fly home.
	{"speed": 6.2, "engine": 1.0, "propeller": 31.0}, # The stunt show.
	{"speed": 4.0, "engine": 0.6, "propeller": 24.0}, # Nothing is running, but someone steers on the phone.
]
