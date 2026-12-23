extends SceneTree
## Kayıt testi (Aşama 4): oyunun TÜM kalıcı ilerleme alanları kaydedilip uygulama yeniden açılmış gibi
## sıfırdan yüklenince aynı gelmeli. Ayrıca: bozuk ana kayıtta yedekten açılır, köy kaydı ayrı dosyada kalır,
## bölüm kilidi ve yıldızlar yeniden açılışta korunur.
## Çalıştırma: godot --headless -s res://tests/kayit_test.gd  → "KAYIT PASS" / "KAYIT FAIL"

const P := preload("res://scripts/progress.gd")
const V := preload("res://scripts/village.gd")
const SKIP := ["inter_gap", "retry_g", "retry_until", "entry_paid_g"]   # oturumluk: reklam sırası ve bedava yeniden deneme hakkı, kasıtlı olarak kaydedilmez

var ok := true


func _fail(msg: String) -> void:
	ok = false
	print("KAYIT FAIL: ", msg)


func _vars(o: Object) -> Array:
	var out := []
	for p in o.get_property_list():
		if p["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE and not SKIP.has(p["name"]):
			out.append(p["name"])
	return out


## Her alanı varsayılandan farklı, geçerli bir değere çevir
func _mutate(a: Object) -> void:
	for n in _vars(a):
		var v = a.get(n)
		match typeof(v):
			TYPE_INT:
				a.set(n, v + 3)
			TYPE_FLOAT:
				a.set(n, 0.35 if v != 0.35 else 0.4)
			TYPE_BOOL:
				a.set(n, not v)
			TYPE_STRING:
				a.set(n, "x_" + n)
			TYPE_ARRAY:
				var arr: Array = (v as Array).duplicate()
				if arr.size() >= 35:
					arr[4] = 5
					arr[20] = 1
				else:
					arr.append(3)
				a.set(n, arr)
			TYPE_DICTIONARY:
				var d: Dictionary = (v as Dictionary).duplicate()
				for k in d.keys():
					var x = d[k]
					if typeof(x) == TYPE_INT:
						d[k] = x + 2
					elif typeof(x) == TYPE_BOOL:
						d[k] = not x
				a.set(n, d)
	# Kurallarla tutarlı değerler (yükleyici geçersizleri düzeltir)
	a.best = 150   # 200+ eski sürüm alevini otomatik açar
	a.skins_owned = [0, 2, 3]
	a.skin = 3
	a.trails_owned = [0, 1]
	a.trail = 1
	a.hearts = 2
	a.daily_date = P.today()
	a.lang = "en"
	a.vol_music = 0.35
	a.vol_sfx = 0.4
	a.gfx_quality = 0   # mutate "Az efekt"i açtı: Düşük ile tutarlı
	a.tap_sens = 2
	a.top_scores = [{"score": 1234, "meters": 210, "date": "2026-12-17"}]
	a.pass_claimed_free = [1, 2]
	a.pass_claimed_prem = [1]
	a.endless_week = 51
	a.spirit_lv = {0: 2, 1: 3, 2: 1, 3: 2, 4: 1, 5: 3, 6: 2, 7: 1}   # MAX_LV 3 içinde (önceki testler 3 bırakabilir)


func _initialize() -> void:
	var a = P.new()
	a.load_data()
	# Gerçek kaydı korumak için önce yedek al
	var keep := FileAccess.get_file_as_bytes(P.SAVE_PATH) if FileAccess.file_exists(P.SAVE_PATH) else PackedByteArray()
	_mutate(a)
	# Günlük/haftalık görevler tarih anahtarına bağlı: bugünün anahtarını koru
	a._refresh_challenges()
	a.save()
	var b = P.new()
	b.load_data()
	var n_ok := 0
	for n in _vars(a):
		var x = a.get(n)
		var y = b.get(n)
		if var_to_str(x) != var_to_str(y):
			_fail("'%s' yeniden açılışta korunmadı: %s -> %s" % [n, var_to_str(x).left(60), var_to_str(y).left(60)])
		else:
			n_ok += 1
	print("KAYIT alan=%d korunan=%d" % [_vars(a).size(), n_ok])
	# Bölüm kilidi: 4. bölüm yıldızlı -> 5. açık kalmalı
	if int(b.level_stars[4]) != 5:
		_fail("bölüm yıldızları korunmadı")
	# Aşama 7 alanları: kayıt sürümü, macera sayaçları, yeni yükseltmeler, görev kimliği
	if b.save_ver < P.SAVE_VER or b.lv_life != a.lv_life or int(b.levels["kor"]) != int(a.levels["kor"]) or int(b.levels["revive"]) != int(a.levels["revive"]) or str(b.daily.get("id", "")) != str(a.daily.get("id", "")):
		_fail("aşama 7 alanları korunmadı: ver=%d lv_life=%s" % [b.save_ver, str(b.lv_life)])
	# Eski kayıt (save_ver yok, yeni anahtarlar yok): varsayılanlarla açılır
	var old := ConfigFile.new()
	old.set_value("kor", "total", 55)
	old.set_value("kor", "levels", {"start": 2, "buddy": 1})
	old.save(P.SAVE_PATH)
	var o = P.new()
	o.load_data()
	if o.kor != 55 or o.level("start") != 2 or o.level("kor") != 0 or o.level("ability") != 0 or int(o.lv_life["boss"]) != 0 or o.save_ver != P.SAVE_VER or not o.daily.has("id"):
		_fail("eski kayıt göçü: kor=%d levels=%s" % [o.kor, str(o.levels)])
	# Bozuk ana kayıt: yedekten açılır
	a.kor = 4321
	a.save()
	a.kor = 9999
	a.save()     # şimdi yedekte 4321, ana kayıtta 9999
	var f := FileAccess.open(P.SAVE_PATH, FileAccess.WRITE)
	f.store_string("[bozuk\n=== ")
	f.close()
	var c = P.new()
	c.load_data()
	print("KAYIT bozuk kayıttan sonra kor=%d" % c.kor)
	if c.kor != 4321:
		_fail("bozuk kayıtta yedekten açılmadı (kor=%d)" % c.kor)
	# Köy kaydı
	var v = V.new()
	v.load_state()
	v.levels["ocak"] = 2
	v.gift_day = 77
	v.save_state()
	var v2 = V.new()
	v2.load_state()
	if int(v2.levels.get("ocak", 0)) != 2 or v2.gift_day != 77:
		_fail("köy kaydı korunmadı")
	_flow()
	# Temizlik
	if keep.size() > 0:
		var w := FileAccess.open(P.SAVE_PATH, FileAccess.WRITE)
		w.store_buffer(keep)
		w.close()
	else:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(P.SAVE_PATH))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(V.PATH))
	print("KAYIT PASS" if ok else "KAYIT FAIL")
	quit(0 if ok else 1)


## İlerleme akışı: sıfır bir oyuncu bölüm bitirir, kilit açılır, yükseltme alır, başarım ve
## günlük görev ödülü kazanır; hepsi uygulama yeniden açılınca korunur.
func _flow() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(P.SAVE_PATH))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(P.BACKUP_PATH))
	var a = P.new()
	a.load_data()
	if a.level_unlocked(1) or not a.level_unlocked(0):
		_fail("yeni oyuncuda bölüm kilitleri yanlış")
	var r: Array = a.finish_level(0, 1 | 4)
	if not a.level_unlocked(1) or int(r[0]) != 2 or int(r[1]) != 50:
		_fail("bölüm bitince kilit/yıldız/Kor yanlış: %s" % str(r))
	var sh: Array = a.record_shards(0, 3)
	a.kor += 500
	var k0: int = a.kor
	var c: int = a.cost("start")
	if not a.buy("start") or a.level("start") != 1 or a.kor != k0 - c:
		_fail("yükseltme satın alma çalışmadı")
	var def: Dictionary = a.daily_def()
	var st := {"meters": 120, "score": 900}
	st[def["stat"]] = int(def["day"])
	var lines: PackedStringArray = a.finish_run(900, st)
	var txt := "\n".join(lines)
	if not a.achieved.has("first"):
		_fail("ilk başarım açılmadı")
	if not bool(a.daily["done"]):
		_fail("günlük görev tamamlanmadı (%s)" % str(def))
	print("KAYIT akış: ", txt.replace("\n", " | "))
	# Bölüm sandığı: dünyanın son bölümünde ilk seferde yeni alev, sonra kalıcı
	var sk0: int = a.skins_owned.size()
	var k1: int = a.kor
	var ch: Dictionary = a.level_chest(6, 3, true)
	print("KAYIT sandık: ", ch)
	if not bool(ch["rare"]) or a.skins_owned.size() != sk0 + 1 or a.kor <= k1:
		_fail("bölüm sandığı nadir ödül/Kor vermedi")
	var ch2: Dictionary = a.level_chest(2, 1, false)
	if bool(ch2["rare"]):
		_fail("tekrar oynanan bölümün sandığı nadir ödül verdi")
	var b = P.new()
	b.load_data()
	if not b.level_unlocked(1) or b.level("start") != 1 or not b.achieved.has("first") or not bool(b.daily["done"]) or b.kor != a.kor or b.total_shards() != 3:
		_fail("ilerleme yeniden açılışta kayboldu")
	print("KAYIT akış kor=%d yıldız=%d parça=%d" % [b.kor, b.level_total_stars(), b.total_shards()])
