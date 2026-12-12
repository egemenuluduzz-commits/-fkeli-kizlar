# 4 Öfkeli Kız: Oyun Planı

Tek kişilik, 2.5D görsel roman. Üniversiteli kızlar aynı evde yaşıyor.
Oyun tek bir akşamda, 18:00 - 23:00 arası 5 saatte geçiyor; her saat 10 gerçek dakika (toplam 50 dakika).
Hikâye henüz yazılmadı; önce görünüm üzerinde çalışılıyor.

## Görünüm (2.5D)
- Ev 3D, kamera üstten ve önden bakar (bebek evi gibi).
- Karakterler 3D dünyanın içinde duran özgün piksel resimlerdir; 6 yönden çizilmiştir ve kameraya göre değişir.
  Resimler `assets/characters` klasöründe, `tools/bake_characters.gd` ile üretilir.
  Sprite'lar kullanıcının verdiği örnek tarzda 18x30 piksel: kızıl dış çizgi, sıcak katmanlı saç, iri iki tonlu
  göz, ağız yok (`tools/pixel_sprites.gd`); konuşma balonunun
  içinde ayrıntılı çizim portreler görünür (480x600, `tools/portrait_art.gd`).
- Konuşmalar ekranın altındaki diyalog kutusunda, saat ekranın üstünde.

## Dış dünya
Daire 6. katta, Ankara'dan esinlenen bir apartman mahallesinde. Kameranın eğimi hiç değişmez;
balkona yürüyünce kamera yalnızca biraz dışarı kayar ve arabaların geçtiği sokak görünür.
Trafik canlı: her aracın istediği hız farklı, öndekini izler (IDM sürüş modeli), kavşak ışıklarında ve yaya
geçidinde durur, dolmuşlar durakta bekler; frende fren lambası yanar ve burun hafifçe iner (`scripts/city.gd`).
Kaldırımlar karo döşeli; ağaçlar bordür tarafında alçak metal korkuluklu çukurlarda, çöp kutuları ve
geçit babaları var. Piksel yayalar (`scripts/pedestrian.gd`) kaldırımın bina tarafında yürür, geçitte arabalara
kırmızı yanınca ve karşıya yetecek süre varsa geçer; birbirlerinin ve arabaların içinden geçmezler.

## Kendi arayüz resimlerin
`assets/ui` klasörüne `dialogue_box.png`, `clock.png`, `button.png` koyulursa oyun bunları kullanır.
Köşelerden 24 piksellik pay gerilmez.

## Yürüme
"Yürü" düğmesi Demet'i WASD / ok tuşları ya da ekran joystick'i ile gezdirir (şimdilik yalnızca Demet'in ve İrem'in yürüme resimleri var).
Eşya engelleri görünenden her kenardan 6 cm dar (`walker.gd` içindeki `GRACE`): eşyaların arasından geçmek kolay, ama içlerinden geçilmez. Duvarlar olduğu gibi. Ekranda dikey uzanan duvarlara yandan 0,42 m'den fazla yaklaşılmaz (`SIDE_HALF`): karton saç ve kollarıyla geniş, yoksa duvarın içine girmiş gibi görünür.

## Açılış, defter ve ışık (`scripts/evening.gd`, `scripts/journal.gd`)
Oyun "Bizim Ev" kapağıyla açılır ("Eve gir"). Sağ üstteki "Defter" (bilgisayarda M / Tab / Esc) oyunu durdurur;
içinde dört kızın fotoğrafları, evin küçük haritası, ışık denemeleri (İkindi, Gün batımı, Gece), "Arayüzü gizle"
ve ses açma/kapama vardır. Bilgisayar kısayolları: WASD yürü, E konuş, L ışığı değiştir, H arayüzü gizle,
fare tekerleği yakınlaştır. Şimdilik saat ve hikâyeden bağımsız bir önizleme.

## Pencereler (`house.gd`, `WINDOWS`)
Her pencerenin kendi biçimi var: Demet'te çok bölmeli, banyoda buzlu cam, cumbada boydan boya ahşap kafes,
Bilge'de bir kanadı odaya açık (adaçayı yeşili), Jale'de ortada vitray kuşağı, yan duvarlarda içte açık
yeşil kepenkler, salonda beyaz yelpaze tepelik ve sardunyalı mermer denizlik, mutfakta vasistas ve fesleğenli denizlik.
İnce kayıtlar camdan derin olmalı (0,3 m), yoksa camın içinde kaybolur.

## Pencereler ve yüzey desenleri
Dört odanın perdeleri, korniş ve ışık zincirleri `scripts/window_dressing.gd` içinde tek bir ağda; yürünebilir alanı değiştirmez.
`clay_surface.gdshader` malzemedeki `pattern` meta değerine göre desen basar: 3 = yatak örtüsü, 4 = duvar kâğıdı.

## Kil görünümü
Ev, eşya ve şehir pastel oyun hamuru gibi: yuvarlak, yumrulu, biraz yamuk; piksel karakterler net kalır.
Yeni eklenen her şey de köşeli değil bu tarzda olmalı. Şekiller `scripts/clay.gd`, renk ve ışık
`scripts/painter.gd` ile `shaders/clay_surface.gdshader` içinde.
Şekiller `assets/clay_meshes.res` içinde hazır durur (açılış hızlı olsun diye). Ev, eşya, şehir ya da `clay.gd`
değişince yeniden üretilir: `Godot.exe --headless --path . --script res://tools/bake_clay.gd`
(üretme yöntemi değiştiyse önce `clay.gd` içindeki `VERSION` artırılır).
Aynı araç yüzey dokularını (parke, karo, sıva, ahşap, kumaş, taş) `assets/surfaces` içine kaydeder;
`surfaces.gd` değişince de çalıştırılır (doku yöntemi değiştiyse oradaki `VERSION` artırılır).

## Türk dairesi ayrıntıları
Kullanıcının verdiği gerçek daire fotoğraflarına göre: antrede bej seramik, sofada ve odalarda kızıl kahve
parke, kırık beyaz duvar, bal rengi geniş kapı kasaları ve camlı ahşap kapılar, antrasit kasalı
beyaz çelik giriş kapısı, ahşap pencere ve balkon kapısı. Yeni eklenenler de buna uymalı.

## Balkan öğrenci evi
Eski Balkan / Osmanlı evlerinden: odaların açıldığı orta sofa, cumba (İrem'in odasında), sedir (cumbada),
ahşap dikmeler ve kepenkler, ahşap merdiven, kilimler. Isınma bugünkü gibi beyaz panel kalorifer petekleriyle
(salon, Oda 1, Oda 4, antre, mutfak; `_radiator()`). Soba yok. Öğrenci evi ayrıntıları: dizüstü
bilgisayarlar, Arda'nın ve Zerrin'in yer yatakları, posterler, kitap yığınları, pizza kutusu, Demet'in odasında sehpasında akustik gitar (yanında pena ve nota defteri), ışık zinciri.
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
4 yatak odası, salon, mutfak, 2 banyo (çamaşır makinesi girişteki banyoda), antre, sofa (hol) ve 2 balkon.
Odaların hepsi farklı büyüklük ve şekilde: Oda 1 L biçiminde yaklaşık 15 m²,
Oda 4 en büyüğü: L biçiminde yaklaşık 18 m² (Jale ile Arda), Oda 2 cumbalı 14 m² (İrem), Oda 3 yaklaşık 11 m² (Bilge ile Zerrin).
İlk Balkan planı yürümek için fazla dardı; oda küçültürken ya da eşya eklerken geçiş payı bırak.

Saklanan eşyalar (evde yok, gerekince çağrılır): küçük yemek masası ve iki sandalye, `Furniture.dining_table(x, z)`.

Eşya modelleri: [Kenney Furniture Kit](https://kenney.nl/assets/furniture-kit), CC0 lisansı (`assets/furniture/License.txt`).

Yazı tipleri: Marcellus (isimler ve konuşmalar), Great Vibes (şimdilik kullanılmıyor), SIL OFL lisansı (`assets/fonts`).

## Kapılar (`scripts/doors.gd`)
Bütün kapıların kanadı var (oda, banyo, salon çift kanat, mutfak, balkonlar, çelik giriş); her biri biraz farklı
(pano, buzlu cam, oluklu; banyo kapıları camsız, iki panolu). Kapı fiziği: biri kanada yürüyünce kapı ondan uzağa döner
(iki yöne de), bırakınca yavaşça kapanır; sonuna kadar açıkken kanat engel olmaz, içinden geçilir. Kanat duvar ve eşyanın içinden geçmez (açılış sınırı ölçülür). Öbür
tarafta biri varsa: daha alt sıradaysa (kedi < ev halkı < oyuncu) itilir ve yoldan çekilir, değilse kapı açılmaz.

## Kedi
Piksel tekir (`scripts/cat.gd`) evde dolaşır, sık sık kapılardan geçip onlarla oynar, arada oturup göz kırpar,
kuyruk sallar. Kapı onu biriyle sıkıştırırsa yol verir ve kaçar.

## Karakterler (7)
Resim klasörleri eski adlarla duruyor: derya = Demet, elif = Jale, kerem = Arda, zeynep = Bilge, ada = Zerrin, melis = İrem.
| İsim | Kim | Oda |
|---|---|---|
| Demet (oyuncu) | Ev arkadaşı | Oda 1 |
| Jale | Ev arkadaşı | Oda 4 (en büyük, L biçimli; Arda ile) |
| Arda | Jale'nin sevgilisi | Jale'nin odası, yer yatağı |
| Bilge | Ev arkadaşı | Oda 3 (Zerrin ile) |
| Zerrin | Bilge'nin liseli kardeşi | Bilge'nin odası, yer yatağı |
| İrem | Ev arkadaşı | Oda 2 |
| Nermin Hanım | Ev sahibi | Karşı daire |

## Süre
- Saat gerçek zamanlı akar: 10 gerçek dakika = 1 oyun saati.
- 50 dakika için yaklaşık 7.000 ila 9.000 kelimelik metin ve odalar arasında dolaşma gerekir.
- **Karar verilecek:** Hızlı okuyan oyuncu bölümü erken bitirirse beklesin mi, "sonraki saate geç" düğmesi mi çıksın? Öneri: düğme.

## Yapım sırası
1. [x] Evin duvarları ve zeminleri, üstte saat, 5 bölüm geçişi
2. [ ] Görünüm üzerinde çalışma (şu an)
3. [ ] Hikâye, diyaloglar, seçimler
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

## Performans (telefon ve tarayıcı)
- `scripts/batcher.gd`: açılıştan sonra, açılış ekranı dururken karelere yayılarak çalışır. Duran parçaları
  malzeme ve bölgeye göre birleştirir; gölgeyi bölge başına yalın bir ağdan düşürür (şehirde yumrusuz kutularla).
  Ekrandaki çizim sayısı yaklaşık 4.000'den 760'a iner, görüntü aynı kalır.
  Hareket eden bir şey eklersen ya `moving` grubuna koy ya da `_process` içeren kendi kodlu düğümü olsun;
  yoksa birleşip yerinde donar. Birleşik ağlar `batch` meta etiketi taşır, engel hesabına katılmaz.
- Web'de piksel yoğunluğu en çok 2x (`export_presets.cfg` içindeki `html/head_include`).
- Oyun sırasında arayüz yalnızca değişince yeniden çizilir (`evening.gd`).

## Web sürümü (telefonda deneme)
`main` dalına her gönderimde GitHub Actions oyunu web için derler ve yayınlar (`.github/workflows/web.yml`):
https://egemenuluduzz-commits.github.io/-fkeli-kizlar/
iPhone'da Safari ile açılır; tam ekran için Paylaş > Ana Ekrana Ekle. Web'de oyun Uyumluluk (Compatibility)
işleyicisiyle çalışır, bu yüzden ışık ve gölgeler bilgisayardakinden biraz sade görünebilir.
