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

## Yürüme
"Yürü" düğmesi Derya'yı WASD / ok tuşları ya da ekran joystick'i ile gezdirir (şimdilik yalnızca Derya'nın yürüme resimleri var).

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
Eski Balkan / Osmanlı evlerinden: odaların açıldığı orta sofa, cumba (Elif'in odasında), sedir (cumbada ve misafir
odasında), ahşap dikmeler ve kepenkler, ahşap merdiven, kilimler, salonda soba. Öğrenci evi ayrıntıları: dizüstü
bilgisayarlar, Ada'nın yer yatağı, posterler, kitap yığınları, pizza kutusu, gitar, ışık zinciri.
Odalar küçük ve şekilleri farklı; kapı önlerine eşya koyarken yürünebilirliği kontrol et.

Ayrıntılar (`scripts/turkish_details.gd`): çaydanlık, cezve, ince belli bardaklar, bakır tepsi ve tavalar,
kavanozlar, zeytinyağı tenekesi, kareli masa örtüsü, simit ve ekmek, damacana; kilimler ve yolluk, dantel,
kolonya, nazar boncuğu, duvar saati, kırlentler, terlikler, kapı önü ayakkabıları, balkonda sardunya ve çamaşırlık.

## Apartman
Giriş kapısının önünde sahanlık: solda aşağı inen ahşap merdiven (asansör yok), karşıda ev sahibi Nermin Hanım'ın dairesi
(bizimkinden büyük, yaklaşık 180 m²: oturma odası, salon, 2 yatak odası, mutfak, banyo).
Yürüme modunda kapısına yaklaşınca "Kapıyı çal" çıkar; bölüm başına bir ara konuşma vardır
(replikler `scripts/neighbour.gd` içinde ve şimdilik örnek).

## Ev
4 yatak odası, girişte misafir odası, salon, mutfak, 2 banyo, antreye açık çamaşır nişi, antre, sofa (hol) ve 2 balkon.
Odaların hepsi farklı büyüklük ve şekilde (kira kavgasının sebeplerinden biri): Oda 1 L biçiminde yaklaşık 15 m²,
Oda 2 14 m² ve cumbalı, Oda 3 ve Oda 4 yaklaşık 11 m².
İlk Balkan planı yürümek için fazla dardı; oda küçültürken ya da eşya eklerken geçiş payı bırak.

Eşya modelleri: [Kenney Furniture Kit](https://kenney.nl/assets/furniture-kit), CC0 lisansı (`assets/furniture/License.txt`).

Yazı tipleri: Great Vibes (isimler) ve Marcellus (konuşmalar), SIL OFL lisansı (`assets/fonts`).

## Karakterler (7)
| İsim | Kim | Kira konusundaki derdi | Oda |
|---|---|---|---|
| Derya | Hukuk 3. sınıf, sözleşme onun üstüne | Her ay açığı o kapatıyor | Oda 1 (en büyük) |
| Elif | Güzel sanatlar | Parası hep geç geliyor | Oda 2 |
| Zeynep | Tıp, sürekli ders çalışıyor | Sessizlik istiyor, fazla ödediğini düşünüyor | Oda 3 |
| Melis | İşletme, sosyal | En küçük oda onda ama herkes eşit ödüyor | Oda 4 (en küçük) |
| Ada | Elif'in liseli yeğeni | Evde kalıyor ama kiraya katılmıyor (öneri) | Elif'in odası |
| Nermin Hanım | Ev sahibi | Kiraya zam istiyor | Karşı daire |
| Kerem | Melis'in arkadaşı | Evde çok kalıyor, faturaya katılmıyor | Girişteki misafir odası |

## Bölümler
| Bölüm | Saat | Başlık | Olay | Oyuncunun kararı |
|---|---|---|---|---|
| 1 | 18:00 | Zam Mesajı | Nermin Hanım zam mesajı atar | Diğerlerine hemen mi söylenecek? |
| 2 | 19:00 | Hesap Kitap | Odalar ve paylar tartışılır | Eşit mi, oda büyüklüğüne göre mi? |
| 3 | 20:00 | Saklananlar | Elif'in geçen ayı ödeyemediği ortaya çıkar | Elif'i savun ya da hesap sor |
| 4 | 21:00 | Kapı Çalıyor | Nermin Hanım ve Kerem gelir | Pazarlık, rest ya da taviz |
| 5 | 22:00 | Son Söz | Ev dağılacak mı? | Son karar |

**Sonlar (öneri):** Birlikte kalırlar / Biri ayrılır / Ev dağılır.

Oyuncu olayları Derya'nın gözünden yaşar. Seçimler her kızla ilişki puanını değiştirir, son bu puanlara göre belirlenir.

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
