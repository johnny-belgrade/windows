# BlueLite PRE_MAX · R055 OP80 · 1. januar 2027.

**Obe izrade dale su identičan ZIP. Svaki od četiri poziva PlanBuild iz novog raspakivanja završio se kodom 0.** Paket je namenjen internoj proveri na Windows 11 Pro x64 en-US. Javno izdanje i postojeći mediji ostaju nepromenjeni.

## A · Ponovljivost izrade

| Korak | A u ms | B u ms |
|---|---:|---:|
| Osnovni ZIP po OP72 v2 | [60,966](R055_OP80_BASEA_POST_20270101.md) | [77,675](R055_OP80_BASEB_POST_20270101.md) |
| Izrada skupa fajlova po OP77 v1 | [262,989](R055_OP80_TREEA_POST_20270101.md) | [248,331](R055_OP80_TREEB_POST_20270101.md) |
| Pakovanje po OP80 v1 | [45,068](R055_OP80_PACKA_POST_20270101.md) | [44,322](R055_OP80_PACKB_POST_20270101.md) |

[Postupak pakovanja](https://github.com/johnny-belgrade/windows/blob/7a2e8b296c3865bd731d0fd478e288263a7ec9f3/development/UUP_WORKSPACE/R055/OP80/New-OP80TestZip-v1.ps1) · SHA-256 `2BEE981F908FE1CD90EDB03A8ABDC8D8D00552BE65B268D07FB35A8F0811B005`. Osnovni ZIP napravljen je dvaput iz neizmenjenih ulaza. Obe kopije odgovaraju OP72, sa 226.862 bajta i SHA-256 `F41734F002490B32A3D03C42F1F8278EFBB6C8A350C9713E7E8C72CC2AEAE91F`. Zatim je primenjen [OP77](OP77/New-BlueLiteSourceDraft_OP77_v1.ps1) sa kontrolnim otiscima sadržaja iz OP79 Journal/DRAFT.json kao zasebnom kontrolom.

Izrada A čita svaki fajl pri pakovanju. Izrada B prvo učitava sve fajlove obrnutim redom. Obe koriste isti redosled upisa, fiksno vreme i kompresiju .NET 11.0.1 na PS7 7.7.1 x64. Interval pakovanja uključuje čitanje, proveru ulaznih bajtova i upis ZIP-a, a završna provera je izvan intervala. [Direktno poređenje](R055_OP80_COMPARE_POST_20270101.md) potvrdilo je jednake bajtove, SHA-256 i SHA-512. Raspakivanje A trajalo je 30,339 ms. Dobijeno je 82 fajla ukupne veličine 684.370 B. Manifesti su prošli sa 81/81 i 73/73, a sintaksna provera sa 55/55 PowerShell fajlova. Ponovljivost je potvrđena na ovom računaru i ovoj verziji okruženja.

[Checkpoint prvog bloka](https://github.com/johnny-belgrade/windows/blob/290bc82e63878559d692dff1ffc283f1881dd28a/BlueLite_Current_Status.md) · [Kontrola 33 originalna UUP fajla i referenci OP76](R055_OP80_INPUT_POST_20270101.md).

## B · Provera raspakovanog paketa

| Build | Lista D4 | Keš | PlanBuild u ms | Zaključani fajlovi | Izlaz |
|---|---|---|---:|---:|---:|
| [26300.10075](R055_OP80_PLAN75_POST_20270101.md) | Zadata | Bez keša | 6517,332 | 97 | 0 |
| [26300.10248](R055_OP80_PLAN48_POST_20270101.md) | Zadata | Bez keša | 6605,883 | 97 | 0 |
| [26300.10253](R055_OP80_PLAN53_POST_20270101.md) | Pored paketa | Bez keša | 6542,253 | 97 | 0 |
| [26300.10248](R055_OP80_APPS48_POST_20270101.md) | Pored paketa | Windows i Apps | 10013,408 | 101 | 0 |

[R055_OP80_PlanBuild_20270101.csv](R055_OP80_PlanBuild_20270101.csv) sadrži otiske arhiva i pojedinačne Git zapise. Za svaku probu raspakovani su zasebna kopija istog internog paketa i odgovarajući originalni UUP ZIP. Pozvan je `Run.ps1 -Mode PlanBuild` sa referencom iz nezavisnog Build zapisa OP76. Za svaku probu potvrđeno je 98 stavki D4, originalni izvor i prolaz provera Factory, D4 i Preflight. Najduža projektovana putanja imala je 147 od dozvoljenih 220 znakova. Četvrti poziv obuhvata dve provere kataloga bez kopiranja sadržaja. [Zbirna provera](R055_OP80_MATRIX_POST_20270101.md) potvrdila je 116 stavki i sve četiri kopije arhiva.

Svaki red je po jedno merenje od pokretanja PS7 do izlaska, sa podprocesima i arhiviranjem. Raspakivanje ulaza i nezavisna kontrola su izvan intervala. Brzina prvog pokretanja, ISO, instalirani prostor i ubrzanje izgradnje ovde nisu mereni. Zadržana D4 lista omogućava lokalnu probu. Važenje mrežnih adresa, kompletan izbor aplikacija, pokretanje preko PRE_MAX.cmd iz ovog ZIP-a i praktična primena promena WSearch ostaju otvoreni. Produkcijska izgradnja, konverzija, izmena slike, registra i VM-a nisu izvršene.

## Čuvanje i čišćenje

[Interni paket](R055_OP80_RETAIN_POST_20270101.md) i [dokazi](R055_OP80_ARCHIVE_POST_20270101.md) nalaze se u `C:\work\_UUP\UUP-history\R055_OP80`.

| Fajl | Bajtovi | SHA-256 |
|---|---:|---|
| BlueLite_PRE_MAX_26300x_R055_OP80_INTERNAL.zip | 228766 | `49D35D6863E20C3F72D4CDA3B7B3AA49011AADD6251A786645517D7082F836CC` |
| OP80-QA.zip | 156337 | `D0E279C0C528E0E4B5B6A5C00522E22FE0DD14A4A99D87A46E0FF1617856D545` |
| OP80-QA.csv | 9152 | `07FFEAF02021A8E116D5C64B5E2A9B29387CC23B3545935324ACBFE531020C20` |

Arhiva dokaza ima 85 stavki, uključujući tri metode, četiri izvorne arhive i dnevnik do ARCHIVE PRE. Ceo dnevnik je u `C:\work\logs\R055_20261121\OP80_20270101`. Posle [popisa](R055_OP80_FREEZE_POST_20270101.md) i provere otisaka [uklonjeno je](R055_OP80_CLOSE_POST_20270101.md) 1.531 privremenih fajlova (11.901.681 B), 92 poddirektorijuma i prazan radni koren OP80. Prethodne arhive i OP14 ostali su sačuvani.

| Merenje u bajtovima | Posle čišćenja |
|---|---:|
| C:\work | 165996910629 |
| C:\work\_UUP\temp | 112006013141 |
| Slobodno na C | 121444229120 |

Nema montiranih slika. OP63 je isključen.

## Sledeći korak

OP81 treba da proveri ulaz preko PRE_MAX.cmd u istom direktorijumu sa originalnim UUP paketom. Prvo utvrditi podrazumevani režim, izbor PowerShell 7 i prosleđivanje lokalne liste i nezavisne reference. Probe ograničiti na planiranje i odbijanje neispravnih ulaza uz proverenu blokadu izgradnje i preuzimanja. Ako ulaz to ne dopušta, pripremiti zasebnu verziju izvornog koda za izolovanu proveru. Postojeće ZIP arhive ostaju neizmenjene.
