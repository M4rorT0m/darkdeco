extends Node3D
## Drop-in experiment: the small part of scripts/world.gd that scene 1's actors and regions use
## (mats, registry, new_builder), so they can be built under a translated node inside the open world.

const Builder = preload("res://scripts/builder.gd")

var mats: Dictionary = {}
var registry: Dictionary = {"paths": {}, "anchors": {}}


func new_builder(node: Node3D, region_name: String) -> Builder:
	return Builder.new(node, region_name, mats, registry)
