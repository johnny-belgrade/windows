# BlueLite PRE_MAX RC6.4 · OP67 · Provera WSearch na kopijama

29.12.2026. · Windows 11 Pro amd64 en-US · PowerShell 7.7.1 x64

**Na tri odvojene kopije SYSTEM vrednost WSearch Start promenjena je sa 2 na 4 i ostala je 4 nakon ponovnog otvaranja.** Svaki drugi prolaz imao je nula upisa. Originalni WIM fajlovi i isporučeni RC6.4 ostali su neizmenjeni. Provera se odnosi na tri ispitana izdanja i rad sa fajlovima. Integracija u produkcijsku skriptu i provera posle instalacije ostaju otvorene.

## Dokaz promene

| Windows 11 Pro | Izvor | Start nakon ponovnog otvaranja | Ostali servisi bez izmene | Dodatni upisi | Uklonjene kopije |
|---|---|---:|---:|---:|---:|
| 26300.10075 | [B6175](R055_OP67_INPUT75_POST_20261229.md) | [4](R055_OP67_TEST75_POST_20261229.md) | 13/13 | [0](R055_OP67_REPEAT75_POST_20261229.md) | [98.828.288 B](R055_OP67_RETIRE75_POST_20261229.md) |
| 26300.10248 | [B604](R055_OP67_INPUT48_POST_20261229.md) | [4](R055_OP67_TEST48_POST_20261229.md) | 13/13 | [0](R055_OP67_REPEAT48_POST_20261229.md) | [98.828.288 B](R055_OP67_RETIRE48_POST_20261229.md) |
| 26300.10253 | [B6253](R055_OP67_INPUT53_POST_20261229.md) | [4](R055_OP67_TEST53_POST_20261229.md) | 13/13 | [0](R055_OP67_REPEAT53_POST_20261229.md) | [98.828.288 B](R055_OP67_RETIRE53_POST_20261229.md) |

- [Početna kontrola](R055_OP67_SOURCE_POST_20261229.md) vezala je svaku sliku za odgovarajući OP42 pokušaj i indeks 1. Očitavanja su upoređena sa [42 zapisa OP66](R055_OP66_Services_26300x_20261229.csv).
- [Skripta za proveru](R055_OP67_ADAPTER_POST_20261229.md) je koristila logiku iz [predloga OP65](OP65/R055_OP65_WSearch_review.patch). U memoriji je proširen samo uslov verzije na tri potvrđene verzije. Funkcije za prevođenje naziva i vrednosti preuzete su iz proverene FinalWim.ps1. Pozivi čitanja i upisa u testu rade isključivo sa privatnim fajlovima. Provera je tražila uključenu opciju za isključivanje indeksiranja. Produkcijska skripta i registar hosta nisu pokretani ili menjani.
- Svaka testirana kopija imala je `Current=1`, `Default=1`, `DelayedAutoStart=1` i nije imala potključ `StartOverride`. Čitač OP66 je u novom PS7 procesu proverio sve servise. Vraćanjem jedinog promenjenog bajta na poziciji 4.763.020 sa 4 na 2 u memoriji dobijen je originalni SHA-256 za svaku kopiju. Pozicija je pronađena čitanjem strukture ključa za svako izdanje. Ne koristiti taj broj kao fiksnu adresu.
- Prvi QA za 10075 izdvojio je razliku između praznog CSV polja i odsutne vrednosti za nepostojeći WMPNetworkSvc. Ispravljeno je samo poređenje tri prazna polja tog odsutnog servisa. Posle prekida potvrđeno je da su radni fajlovi za 10075 već uklonjeni i da postoje sve potvrde. Brisanje nije ponovljeno.
- [Završna kontrola](R055_OP67_COMPARE_POST_20261229.md) potvrdila je ista tri originalna WIM otiska, profile, skripte, distribucioni ZIP i 18 potvrda. Ovaj test nije merio promenu brzine, veličinu novog ISO-a ili zauzeće instaliranog sistema. Za prethodne rezultate videti [OP64](R055_OP64_10253_Timings_20261229.md).

### SHA-256 fajlova SYSTEM

**26300.10075**

- Ulaz `71BE3C8AD26249B43F955D64AB7860B930E04FB1446EA961BDD4155BF0CB99B4`
- Test kopija `E5C3F075D4F978E46030462F4D160C04BEADFE6081C54C2AC77A34C6AD3AD765`

**26300.10248**

- Ulaz `C513150071BA63237F4E96270591303BC3249F2D5713DA07AB608527E2C112DA`
- Test kopija `A95745B027A5A7136DE4A916A5CCC0D484F459BD80B6A92E656181D3F65003E2`

**26300.10253**

- Ulaz `74CEC105A03B42F9586D96CAE0E7E96A6A8AC65B53D65619385C7048DD4CBA23`
- Test kopija `787496122143C75AE192B1BBE566FF6B0D28810A9D4FB732AFCD4CDE49A00718`

## Prostor i arhive

| Merenje u bajtovima | [Početak](R055_OP67_GATE_POST_20261229.md) | [Posle čišćenja](R055_OP67_CLOSE_POST_20261229.md) |
|---|---:|---:|
| C:\work | 166.077.596.427 | 165.986.323.796 |
| C:\work\_UUP\temp | 112.099.402.549 | 112.006.013.141 |
| Slobodno na C | 122.235.351.040 | 122.325.602.304 |

**Neto smanjenje C:\work u tom preseku iznosi 91.272.631 B.** Tri grupe privremenih kopija ukupno su imale 296.484.864 B. Napravljene su i uklonjene tokom rada pa nisu dodatna neto ušteda. Za jednu grupu rezervisan je proračun rasta od 135 MB. Zbir dužina fajlova i slobodan prostor na particiji mere se odvojeno.

[Pregled prostora](R055_OP67_SPACE_POST_20261229.md) i [provera preostalih fajlova](R055_OP67_REVIEW_POST_20261229.md) razdvojili su diskove, priključene medije i izvore od radnih kopija. Aktivne zavisnosti su sačuvane. Za 152 sirova snimka ranijih instalacionih proba potvrđeni su putanja, vreme i dužina prema [popisu OP63](R055_OP67_FRAMES_POST_20261229.md). Uklonjene su samo potvrđene nekomprimovane kopije u pet koraka, [OP50 (18)](R055_OP67_FR50_POST_20261229.md), [OP51 (12)](R055_OP67_FR51_POST_20261229.md), [OP52 (7)](R055_OP67_FR52_POST_20261229.md), [OP53 (72)](R055_OP67_FR53_POST_20261229.md), [OP60 (43)](R055_OP67_FR60_POST_20261229.md). Posle svake grupe ponovo je pročitan svaki član arhive.

U `C:\work\_UUP\UUP-history\R055_OP67` sačuvani su sledeći fajlovi.

- [Frames.zip](R055_OP67_COMPRESS_POST_20261229.md) sadrži 152 snimka, ukupno 1.898.790 B. SHA-256 `9C554CB8987C9BFFEBB4DFA6A742E227C0186E3E5C6DBB59F96723F2872D355C`. Za vraćanje koristiti relativnu putanju, SHA i vreme iz Frames.csv. Snimci su ostali lokalni.
- [OP67-Search-QA.zip](R055_OP67_ARCHIVE_POST_20261229.md) sadrži 120 stavki zaključno s proverom snimaka, 60.014 B, uz OP67-Search-QA.csv. SHA-256 `AF0F36834543DE7B8BC3836EBD966DEDB731C1A877782C38678BE0F36B27D766`.
- Posebni direktorijumi 10075, 10248 i 10253 čuvaju po šest potvrda. Ceo dnevnik se nalazi u `C:\work\logs\R055_20261121\OP67_20261229`.

**ONE NEXT** · Pripremiti i proveriti izdvojenu izmenu za WSearch u radnoj kopiji FinalWim.ps1. Uključiti obe vrednosti opcije profila, nepoznatu verziju, odsutan ključ, grešku upisa i neuspešno ponovno čitanje. Zadržati ostale servise bez izmene. Bez izmene originala, gradnje, instalacije ili objave izdanja.
