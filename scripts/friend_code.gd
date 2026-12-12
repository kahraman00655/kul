extends RefCounted
## Arkadaş hayaleti: rekor turunun yolunu kısa bir metin koduna çevirir ve geri açar.
## Sunucu yok: kod panoya kopyalanır, arkadaş yapıştırınca onun alevine karşı yarışırsın.
## Biçim: "ASHBOUND1:" + base64(deflate(veri)). Veri: başlık + her 0,5 sn için (metre farkı u16, y u8).

const PREFIX := "ASHBOUND1:"
const FRIEND_PATH := "user://friend_ghost.dat"
const STEP := 5            # 0,1 sn'lik örneklerden her 5'incisi
const Y_UNIT := 6.0
const M_UNIT := 0.1
const MAX_SAMPLES := 4000  # ~33 dk, bozuk kodlara karşı sınır


static func encode(path: PackedVector2Array) -> String:
	if path.size() < 20:
		return ""
	var buf := StreamPeerBuffer.new()
	buf.put_float(path[0].x)
	var n := int(ceil((path.size() - 1) / float(STEP))) + 1
	buf.put_u16(n)
	var prev := path[0].x
	for k in n:
		var p := path[mini(k * STEP, path.size() - 1)]
		var dm := clampi(roundi((p.x - prev) / M_UNIT), 0, 65535)
		prev += dm * M_UNIT
		buf.put_u16(dm)
		buf.put_u8(clampi(roundi(p.y / Y_UNIT), 0, 255))
	var raw := buf.data_array
	var packed := raw.compress(FileAccess.COMPRESSION_DEFLATE)
	var sz := StreamPeerBuffer.new()
	sz.put_u32(raw.size())
	return PREFIX + Marshalls.raw_to_base64(sz.data_array + packed)


## Kodu yola çevirir. Geçersizse boş dizi döner.
static func decode(code: String) -> PackedVector2Array:
	var out := PackedVector2Array()
	var s := code.strip_edges()
	var at := s.find(PREFIX)
	if at < 0:
		return out
	s = s.substr(at + PREFIX.length()).split(" ")[0].split("\n")[0]
	var bytes := Marshalls.base64_to_raw(s)
	if bytes.size() < 8:
		return out
	var hdr := StreamPeerBuffer.new()
	hdr.data_array = bytes.slice(0, 4)
	var raw_size := hdr.get_u32()
	if raw_size < 6 or raw_size > 6 + MAX_SAMPLES * 3:
		return out
	var raw := bytes.slice(4).decompress(raw_size, FileAccess.COMPRESSION_DEFLATE)
	if raw.size() != raw_size:
		return out
	var buf := StreamPeerBuffer.new()
	buf.data_array = raw
	var m := buf.get_float()
	var n := buf.get_u16()
	if n < 4 or raw.size() < 6 + n * 3:
		return out
	var pts := PackedVector2Array()
	for k in n:
		m += buf.get_u16() * M_UNIT
		pts.append(Vector2(m, buf.get_u8() * Y_UNIT))
	# 0,1 sn aralığına geri aç (hayalet bu hızla oynatır)
	for k in pts.size() - 1:
		for j in STEP:
			out.append(pts[k].lerp(pts[k + 1], j / float(STEP)))
	out.append(pts[pts.size() - 1])
	return out


static func distance(path: PackedVector2Array) -> int:
	if path.size() < 2:
		return 0
	return int(path[path.size() - 1].x - path[0].x)


static func save_friend(path: PackedVector2Array) -> void:
	var f := FileAccess.open(FRIEND_PATH, FileAccess.WRITE)
	if f != null:
		f.store_var(path)
		f.close()


static func load_friend() -> PackedVector2Array:
	if FileAccess.file_exists(FRIEND_PATH):
		var f := FileAccess.open(FRIEND_PATH, FileAccess.READ)
		if f != null:
			var v: Variant = f.get_var()
			f.close()
			if v is PackedVector2Array:
				return v
	return PackedVector2Array()


static func clear_friend() -> void:
	if FileAccess.file_exists(FRIEND_PATH):
		DirAccess.remove_absolute(FRIEND_PATH)
