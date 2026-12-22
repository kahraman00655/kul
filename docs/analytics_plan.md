# ASHBOUND – Firebase Analytics planı

**Durum:** Hazırlık. Oyun olayları `scripts/analytics.gd` üzerinden bildiriyor, ama Firebase
**bağlı değil**. Olaylar şu an hiçbir sunucuya gitmiyor; yalnızca bellekte son 50 olay tutuluyor.

## Olaylar

| Olay | Ne zaman | Parametreler |
|---|---|---|
| `game_start` | Her tur başlangıcı | `daily` (günün turu mu), `runs` (o ana kadarki tur sayısı) |
| `first_death` | Oyuncunun ilk turu bittiğinde | `meters`, `cause` |
| `replay` | Sonuç ekranında "Tekrar" | `meters` (biten turun mesafesi) |
| `world_enter` | Tur içinde yeni dünyaya geçiş | `world`, `meters` |
| `upgrade_purchase` | Yükseltme ya da güç satın alma | `id`, `kind` (`upgrade`/`power`) |
| `task_complete` | Tur görevi ya da başarım tamamlandı | `kind` (`run_goal`/`achievement`), `stat` |
| `ad_watch` | Ödüllü reklam kapandı | `placement` (`revive`/`world`/`kor`), `rewarded` |
| `session_end` | Uygulama arka plana geçti ya da kapandı | `seconds` (oturum süresi) |
| `new_record` | Kişisel rekor kırıldı | `meters`, `score` |

## Bakılacak ölçüler
- İlk 5 dakika: `game_start` → `first_death` mesafesi, ilk oturumda `replay` oranı.
- Elde tutma: Firebase'in kendi D1/D7 raporları + `session_end.seconds` ortalaması.
- Dünya hunisi: `world_enter` dağılımı (oyuncular en çok hangi dünyada sönüyor).
- Ekonomi: `upgrade_purchase` sıklığı, `ad_watch` içinde `rewarded=true` oranı.

## Gerçekten bağlamak için gerekenler (yapılmadı)
1. Firebase konsolunda proje açılması ve Android uygulamasının (paket adı) eklenmesi.
2. `google-services.json` dosyası.
3. Godot 4 için bir Firebase Analytics Android eklentisi (`android/plugins` altına) ve
   dışa aktarma ayarında etkinleştirilmesi. Eklentinin singleton adı `analytics.gd` içindeki
   `BACKENDS` listesinde olmalı (yoksa eklenir).
4. Gizlilik politikasında analitik verisinin belirtilmesi, Play Console "Veri güvenliği" formu.
5. Cihazda Firebase DebugView ile olayların geldiğinin doğrulanması.

## 1.91: Firebase Analytics açık
- Eklenti: godotx_firebase 3.1.0 `firebase_analytics` modülü (android/firebase_analytics/*.aar), export_presets `firebase/enable_analytics=true`.
- crashlog.gd Firebase çekirdeği hazır olunca `GodotxFirebaseAnalytics` eklentisini başlatır, izin: yalnızca `analytics_storage`; reklam depolama/kişiselleştirme izni verilmez. Sonra `analytics.gd attach()`.
- Yeni olaylar: level_start (level, world, fails), level_complete (level, stars, hits, seconds), level_fail (level, pct, cause), boss_start (boss, level), boss_defeat (boss, first). Oturum ve geri dönüş (retention) Firebase'in otomatik olaylarıyla ölçülür.
- Firebase konsolunda: Analytics > Events / Retention. Huni önerisi: level_start(level=1) → level_complete(level=1) → level_complete(level=7) → boss_defeat(boss=1).
