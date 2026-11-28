extends RefCounted
## Global simulation clock. Actors derive their pose from Sim.t so that the world is
## deterministic: t = 0 reproduces the concept-art composition exactly.

static var t: float = 0.0
static var frozen: bool = false
static var shot_mode: bool = false
## Active scene name (see main.gd SCENES) and the spawn point the walker arrives at after a
## scene switch ("" = the scene's own start pose). Static, so they survive the scene reload.
static var scene: String = ""
static var spawn: String = ""
