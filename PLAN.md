# 4 Öfkeli Kız: Oyun Planı

Tek kişilik, 2.5D görsel roman. Üniversiteli 4 kız aynı evde yaşıyor ve kira yüzünden anlaşamıyor.
Hikâye tek bir akşamda, 5 saatte geçiyor. Her saat bir bölüm ve 10 dakika sürüyor (toplam 50 dakika).

> İsimler, kişilikler ve olaylar **öneridir**. İstediğini değiştir.

## Görünüm (2.5D)
- Ev 3D, kamera üstten ve önden bakar (bebek evi gibi).
- Karakterler 3D dünyanın içinde duran özgün piksel resimlerdir; 6 yönden çizilmiştir ve kameraya göre değişir.
  Resimler `assets/characters` klasöründe, `tools/bake_characters.gd` ile üretilir.
  Sprite'lar kullanıcının verdiği örnek tarzda 18x30 piksel: kızıl dış çizgi, sıcak katmanlı saç, iri iki tonlu
  göz, ağız yok (`tools/pixel_sprites.gd`); konuşma balonunun
  içinde ayrıntılı çizim portreler görünür (480x600, `tools/portrait_art.gd`).
- Konuşmalar ekranın altındaki diyalog kutusunda, saat ekranın üstünde.

## Dış dünya
Daire 2. katta, Ankara'dan esinlenen bir apartman mahallesinde. Kameranın eğimi hiç değişmez;
balkona yürüyünce kamera yalnızca biraz dışarı kayar ve arabaların geçtiği sokak görünür.

## Kendi arayüz resimlerin
`assets/ui` klasörüne `dialogue_box.png`, `clock.png`, `button.png` koyulursa oyun bunları kullanır.
Köşelerden 24 piksellik pay gerilmez.

## Başlık ekranı ve açılış sahnesi (`scripts/title_screen.gd`, `scripts/prologue.gd`)
Başlık: arkada akşam sokağı, "4 Öfkeli Kız", dört kız ve kedi piksel hâlleriyle, "Başla".
Sonra 17:00 açılışı: kafede barista Demet (kahve, bardak parlatma, masa silme; pencere öğleden akşama döner,
lambalar yanar) -> 17:00 iş arkadaşına devir -> iki barın arasındaki apartman kapısı, canlı öğrenci sokağı ->
lobi ve asansör -> 6. kat sahanlığı. "Geç" ile atlanabilir. Dekorlar `scripts/sets.gd` (evden uzakta ayrı setler),
figuranlar `scripts/extra.gd`. Ses yok; sesler sonra eklenecek.
Eve girince İrem elinde böcekle Bilge'yi kovalar ("KAÇMAA!"), Demet: "....".

## Ev içi açılış (`scripts/opening.gd`)
Açılış menüsü (`scripts/start_menu.gd`): oyunun adı, başlangıç saati ve "Başla"; saat ancak o zaman işler.
Oyuncu bölümleri görmez, üstte yalnızca saat var. Düşünceler ekranın altında büyük düşünce balonunda çıkar.
Gidilecek yeri yalnızca yerde nefes alan pembe halka ima eder; 1 dakika gidilmezse Demet'in başının üstünde
yerinden oynamayan minik bir yön oku çıkar (yönerge yazısı `SHOW_OBJECTIVE` ile açılabilir).
Halılar sade ve pastel (göze batmasınlar). Oyuncu oktan sapıp
dolaşabilir ama kızların oda kapıları (Oda 2, 3, 4) başta kapalıdır (`House.set_room_door()` ile açılır).
Sıra: sahanlıkta kilitli kapı -> anahtarla aç (kilit sesi, kapı içeri açılır, gıcırdar) -> içeri gir ->
"Acaba Jale kirayı attı mı?" -> anahtarı ayakkabılıktaki kâseye bırak -> "Atmadıysa nasıl konuşacağım?" ->
odadan pijamaları al -> banyo kapısı -> mutfaktan sesler, "Kulak ver". Mutfaktaki konuşma henüz yazılmadı.
Sesler (kilit, gıcırtı, anahtarın kâseye düşmesi) dosya olmadan kodla üretilir: `scripts/sounds.gd`.

## Yürüme
"Yürü" düğmesi Demet'i WASD / ok tuşları ya da ekran joystick'i ile gezdirir (şimdilik yalnızca Demet'in yürüme resimleri var).

## Kil görünümü
Ev, eşya ve şehir pastel oyun hamuru gibi: yuvarlak, yumrulu, biraz yamuk; piksel karakterler net kalır.
Yeni eklenen her şey de köşeli değil bu tarzda olmalı. Şekiller `scripts/clay.gd`, renk ve ışık
`scripts/painter.gd` ile `shaders/clay_surface.gdshader` içinde.
Şekiller `assets/clay_meshes.res` içinde hazır durur (açılış hızlı olsun diye). Ev, eşya, şehir ya da `clay.gd`
değişince yeniden üretilir: `Godot.exe --headless --path . --script res://tools/bake_clay.gd`
(üretme yöntemi değiştiyse önce `clay.gd` içindeki `VERSION` artırılır).

## Türk dairesi ayrıntıları
Kullanıcının verdiği gerçek daire fotoğraflarına göre: antrede bej seramik, sofada ve odalarda kızıl kahve
parke, kırık beyaz duvar, bal rengi geniş kapı kasaları ve camlı ahşap kapılar, antrasit kasalı
beyaz çelik giriş kapısı, ahşap pencere ve balkon kapısı. Yeni eklenenler de buna uymalı.

## Balkan öğrenci evi
Eski Balkan / Osmanlı evlerinden: odaların açıldığı orta sofa, cumba (İrem'in odasında), sedir (cumbada ve misafir
odasında), ahşap dikmeler ve kepenkler, ahşap merdiven, kilimler, salonda soba. Öğrenci evi ayrıntıları: dizüstü
bilgisayarlar, Arda'nın ve Zerrin'in yer yatakları, posterler, kitap yığınları, pizza kutusu, gitar, ışık zinciri.
Odalar küçük ve şekilleri farklı; kapı önlerine eşya koyarken yürünebilirliği kontrol et.

Ayrıntılar (`scripts/turkish_details.gd`): çaydanlık, cezve, ince belli bardaklar, bakır tepsi ve tavalar,
kavanozlar, zeytinyağı tenekesi, kareli masa örtüsü, simit ve ekmek, damacana; kilimler ve yolluk, dantel,
kolonya, nazar boncuğu, antrede anahtar kâseli ayakkabılık, duvar saati, kırlentler, terlikler, kapı önü ayakkabıları, balkonda sardunya ve çamaşırlık.

## Apartman
Daire 6. katta. Giriş kapısının önünde sahanlık: solda ahşap merdiven, sağ arkada asansör, karşıda ev sahibi Nermin Hanım'ın dairesi
(bizimkinden büyük, yaklaşık 180 m²: oturma odası, salon, 2 yatak odası, mutfak, banyo).
Yürüme modunda kapısına yaklaşınca "Kapıyı çal" çıkar; bölüm başına bir ara konuşma vardır
(replikler `scripts/neighbour.gd` içinde ve şimdilik örnek).

## Ev
4 yatak odası, girişte misafir odası, salon, mutfak, 2 banyo, antreye açık çamaşır nişi, antre, sofa (hol) ve 2 balkon.
Odaların hepsi farklı büyüklük ve şekilde (kira kavgasının sebeplerinden biri): Oda 1 L biçiminde yaklaşık 15 m²,
Oda 4 en büyüğü: L biçiminde yaklaşık 18 m² (Jale ile Arda), Oda 2 cumbalı 14 m² (İrem), Oda 3 yaklaşık 11 m² (Bilge ile Zerrin).
Banyolar: arka banyoyu Demet ile İrem, girişteki banyoyu Bilge ile Jale kullanır.
İlk Balkan planı yürümek için fazla dardı; oda küçültürken ya da eşya eklerken geçiş payı bırak.

Eşya modelleri: [Kenney Furniture Kit](https://kenney.nl/assets/furniture-kit), CC0 lisansı (`assets/furniture/License.txt`).

Yazı tipleri: Marcellus (isimler ve konuşmalar; okunaklı olsun diye isimlerde de), Great Vibes (şimdilik kullanılmıyor), SIL OFL lisansı (`assets/fonts`).

## Kedi
Salonda pencere dibinde oturan piksel tekir (scripts/cat.gd); göz kırpar, kuyruk sallar.

## Karakterler (7)
Resim klasörleri eski adlarla duruyor: derya = Demet, elif = Jale, kerem = Arda, zeynep = Bilge, ada = Zerrin, melis = İrem.
| İsim | Kim | Kira konusundaki derdi | Oda |
|---|---|---|---|
| Demet (oyuncu) | Psikoloji, kafelerde çalışıyor; grubun annesi | Herkesi bir arada tutmaktan yoruldu, Jale'yi de o doyuruyor | Oda 1 |
| Jale | Resim, Ankaralı | Parası Arda'ya gidiyor, Arda'ya kötü davranılmasından şikâyetçi | Oda 4 (en büyük, L biçimli; Arda ile) |
| Arda | Jale'nin sevgilisi, istatistik | Eve bira alınmamasından şikâyetçi | Jale'nin odası, yer yatağı |
| Bilge | Tıbbi sekreterlik, Mardinli, titiz | Jale tuvaleti temizlemiyor | Oda 3 (Zerrin ile) |
| Zerrin | Bilge'nin liseli kardeşi (açıktan) | 2 haftalığına gelip 3 aydır kalıyor | Bilge'nin odası, yer yatağı |
| İrem | Eve yeni gelen kız | Jale'nin büyük odasını istiyor, Nermin Hanım'la gizli iş birliği | Oda 2 (Demet ile aynı banyo) |
| Nermin Hanım | Ev sahibi, karşı dairede | Kira gecikiyor; kentsel dönüşüme sıcak bakıyor | Karşı daire |

## Bölümler
| Bölüm | Saat | Başlık | Olay | Oyuncunun kararı |
|---|---|---|---|---|
| 1 | 18:00 | Zam Mesajı | Nermin Hanım zam mesajı atar | Diğerlerine hemen mi söylenecek? |
| 2 | 19:00 | Hesap Kitap | Odalar ve paylar tartışılır | Eşit mi, oda büyüklüğüne göre mi? |
| 3 | 20:00 | Saklananlar | Jale'nin geçen ayı ödeyemediği ortaya çıkar | Jale'yi savun ya da hesap sor |
| 4 | 21:00 | Kapı Çalıyor | Nermin Hanım gelir | Pazarlık, rest ya da taviz |
| 5 | 22:00 | Son Söz | Ev dağılacak mı? | Son karar |

**Sonlar (öneri):** Birlikte kalırlar / Biri ayrılır / Ev dağılır.

Oyuncu olayları Demet'in gözünden yaşar. Seçimler her kızla ilişki puanını değiştirir, son bu puanlara göre belirlenir.

## Süre
- Saat gerçek zamanlı akar: 10 gerçek dakika = 1 oyun saati.
- 50 dakika için yaklaşık 7.000 ila 9.000 kelimelik metin ve odalar arasında dolaşma gerekir.
- **Karar verilecek:** Hızlı okuyan oyuncu bölümü erken bitirirse beklesin mi, "sonraki saate geç" düğmesi mi çıksın? Öneri: düğme.

## Yapım sırası
1. [x] Evin duvarları ve zeminleri, üstte saat, 5 bölüm geçişi
2. [ ] Diyalog kutusu, seçimler, ilişki puanı
3. [ ] Geçici karakter görselleri ve odalar arası geçiş
4. [ ] 1. bölümün tam metni (oynanabilir deneme)
5. [ ] 2–5. bölümler ve sonlar
6. [ ] Kayıt sistemi, ana menü, ayarlar (50 dakikalık oyunda kayıt şart)
7. [ ] Gerçek çizimler, eşyalar, ses ve müzik
8. [ ] Telefonda test ve mağaza hazırlığı

## App Store için gerekenler
- **Mac ve Xcode:** iOS sürümü Windows'ta çıkarılamaz.
- **Apple Developer Program:** yıllık 99 USD.
- Uygulama kimliği (Bundle ID), simge, ekran görüntüleri, gizlilik politikası, yaş derecelendirmesi.
- Dikey ekran (1080×1920 tasarım, iPhone 14 ve sonrası); ayrıntılar `IOS.md` dosyasında.
- Çizim ve müziklerin kullanım hakkı sende olmalı.
- Google Play de istenirse: Windows'tan çıkarılabilir, tek seferlik 25 USD.
