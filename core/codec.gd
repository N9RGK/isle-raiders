class_name CoreCodec
extends RefCounted
## Packs the fast-changing part of the game (units and boats) for the network.
## Little-endian. Layout in docs/PROTOCOL.md, golden bytes in tests/golden/codec.json.

const UNIT_BYTES := 12
const POS := 2048.0  # islands up to 31 tiles wide


static func pack(sim: CoreSim) -> PackedByteArray:
	var b := StreamPeerBuffer.new()
	b.put_u32(sim.tick)
	b.put_u16(sim.units.size())
	for u in sim.units:
		b.put_u16(u.id)
		b.put_u8(u.kind_index)
		b.put_u8(sim.squads.find(u.squad) if u.squad != null else 255)
		b.put_u16(clampi(roundi(u.x * POS), 0, 65535))
		b.put_u16(clampi(roundi(u.y * POS), 0, 65535))
		b.put_u8(clampi(ceili(u.hp / u.max_hp * 255.0), 0, 255))
		b.put_u8((1 if u.moving else 0) | (2 if u.fighting else 0) | (4 if u.slot == 0 and u.squad != null and u.squad.leader != "" else 0) | (8 if not u.loot.is_empty() else 0) | (16 if u.down else 0) | (32 if u.squad != null and u.squad.netted > 0.0 else 0) | (64 if u.under else 0) | (128 if u.stun > 0.0 else 0))
		b.put_u16(roundi(fposmod(u.facing, TAU) / TAU * 65535.0))
	b.put_u8(sim.boats.size())
	for o in sim.boats:
		b.put_u16(o.id)
		b.put_u8(sim.kinds.find(o.kind))
		b.put_u8(o.count)
		b.put_16(clampi(roundi(o.x * 256.0), -32768, 32767))
		b.put_16(clampi(roundi(o.y * 256.0), -32768, 32767))
		b.put_u16(roundi(fposmod(o.facing, TAU) / TAU * 65535.0))
	return b.data_array


## Returns {} when the bytes are not a valid snapshot.
static func unpack(bytes: PackedByteArray) -> Dictionary:
	if bytes.size() < 7:
		return {}
	var b := StreamPeerBuffer.new()
	b.data_array = bytes
	var out := {"tick": b.get_u32(), "units": [], "boats": []}
	var n := b.get_u16()
	if bytes.size() < 7 + n * UNIT_BYTES:
		return {}
	for i in n:
		out.units.append({"id": b.get_u16(), "kind": b.get_u8(), "squad": b.get_u8(),
			"x": b.get_u16() / POS, "y": b.get_u16() / POS, "hp": b.get_u8() / 255.0,
			"flags": b.get_u8(), "facing": b.get_u16() / 65535.0 * TAU})
	var m := b.get_u8()
	if bytes.size() < 7 + n * UNIT_BYTES + m * 10:
		return {}
	for i in m:
		out.boats.append({"id": b.get_u16(), "kind": b.get_u8(), "count": b.get_u8(),
			"x": b.get_16() / 256.0, "y": b.get_16() / 256.0, "facing": b.get_u16() / 65535.0 * TAU})
	return out
