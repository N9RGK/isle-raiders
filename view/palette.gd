class_name Palette
extends RefCounted
## Every color in the game, in one place.

const FOG := Color("ecc4b0")
const SEA := Color("2f8088")
const SEA_DEEP := Color("27646f")
const FOAM := Color("fbeee0")
const GRASS: Array[Color] = [Color("8fae62"), Color("a5bb6c"), Color("bcc77d")]  # by level
const SAND := Color("ecd3a2")
const CHALK := Color("f4e4cb")
const CHALK_LOW := Color("d2a98f")
const PATH := Color("d9bd8c")
const INK := Color("3d3047")
const WOOD := Color("8a5f4b")
const WOOD_DARK := Color("5f4240")
const THATCH := Color("d99a4e")
const STONE := Color("cdbfb4")
const STONE_DARK := Color("9d8f92")
const LEAF := Color("5f8a5a")
const LEAF_LIGHT := Color("7fa75f")
const SKIN := Color("e2ab86")
const STEEL := Color("c9d2d6")
const CRYSTAL := Color("74f2dc")
const MAGE := Color("6a4c93")
const MAGE_STONE := Color("b9a9cf")
const EMBER := Color("ff9440")
const GOLD := Color("ffc94d")
const FOE := Color("2b2a45")
const FOE_MASK := Color("e9efe2")
const FOE_GLOW := Color("b7f26b")
const RAT := Color("4d4358")
const WOOL := Color("fff6ea")
const PAPER := Color("fbf0df")
const PLAYERS: Array[Color] = [Color("d9483b"), Color("7a55c7"), Color("2f7fd0"), Color("e0851a"), Color("cf4f97"), Color("2d9a78"),
	Color("f0cb2e"), Color("5cc8e0"), Color("8fd13f"), Color("f6f1e7")]
const NOBODY := Color("8f8a94")


## Words on top of a player's color.
static func on_player(index: int) -> Color:
	return INK if player(index).get_luminance() > 0.45 else Color.WHITE


static func player(index: int) -> Color:
	return PLAYERS[index % PLAYERS.size()] if index >= 0 else NOBODY
