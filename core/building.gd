class_name CoreBuilding
extends RefCounted

var id: int
var kind: String
var spec: Dictionary
var tile: int
var hp: float
var owner := -1  # who built it, and so who may sell it
var spent := 0
var max_hp: float
var wait := 0.0
var targets: Array[CoreUnit] = []
var bonus: Array[String] = []
