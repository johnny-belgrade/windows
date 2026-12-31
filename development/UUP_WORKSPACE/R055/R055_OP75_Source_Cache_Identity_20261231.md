# BlueLite PRE_MAX · R055 OP75 · 31.12.2026.

**Provera UUID-a i poređenje sa nezavisnim katalogom su prošli. Sam OP45 ne potvrđuje nezavisno sadržaj lokalne D4 liste.** Kada je u kopiji za 26300.10248 ostao ispravan UUID, a samo je očekivani SHA-1 za `DesktopDeployment.cab` preuzet iz 26300.10253, direktni OP45 je prihvatio izmenjenu listu. CacheSeed je istu listu odbio pri poređenju sa sačuvanim katalogom.

[Nezavisno proverena matrica](R055_OP75_MATRIX_POST_20261231.md) sadrži **20 rezultata**. Osam kontrolnih proba je prihvaćeno, deset pogrešnih kombinacija je očekivano odbijeno, a dve probe pokazuju ograničenja provere. Nema dokaza da je pogrešan fajl kopiran u stvarnu izradu. Objavljivanje nove verzije ostaje na **HOLD**.

## Šta dokazi pokazuju

1. **Izbor izvora.** Svaki od tri originalna ZIP-a sa svojom D4 listom prošao je proveru svih 98 stavki. Tri probe sa listom druge verzije odbijene su kodom 17 pre formiranja radnog sadržaja.
2. **Isti UUID uz jednu promenu.** U DERIVED48 izvor nema zasebna tri dokumenta o sadržaju. OP45 je izveo spisak, pravila preimenovanja i kontrolne sume iz same liste, pa njihova međusobna saglasnost nije dodatna potvrda porekla. Ista izmenjena lista je u ACTIVE48 i OFFICIAL48 odbijena u odnosu na nezavisno sačuvani katalog. U poslednjoj probi izmenjene su obe prosleđene liste.
3. **Sadržaj fajla.** Ista kopija CAB-a od 11.748.536 B prošla je proveru sa `-FullHash` za 10248 i odbijena je za 10075 i 10253. U kontrolnim manifestima veličina je bila jednaka stvarnom fajlu kako bi se posebno proverio otisak. Za 10075 i 10253 korišćene su njihove potvrđene liste. Njihovi zasebni CAB fajlovi nisu bili u pregledanim radnim direktorijumima i nisu preuzimani.
4. **Granica provere metapodataka.** PLAN75 bez `-FullHash` prihvatio je manifest za 10075 uz fizičku kopiju iz 10248. Brojač ponovo izračunatih otisaka bio je nula. Isti slučaj sa `-FullHash` vraća `CACHE_SOURCE_SHA1`. Režim planiranja sam ne daje potvrdu sadržaja.

## Izvršeni slučajevi

Kod 0 znači da je konkretna provera prihvatila ulaz. Kod 17 znači da ga je odbila. Vreme obuhvata jedno pokretanje procesa u PowerShellu 7.7.1 x64. Ovo su vremena provera izvora ili keša.

| Zapis | Uslov | Kod | ms | Ishod ili razlog |
|---|---|---:|---:|---|
| [MATCH75](R055_OP75_MATCH75_POST_20261231.md) | 10075, ispravan D4 | 0 | 4825,805 | 98/98 stavki |
| [UUID75](R055_OP75_UUID75_POST_20261231.md) | 10075 uz D4 verzije 10248 | 17 | 476,286 | ORIGINAL_WINDOWS_QUEUE_UUID_OR_COUNT |
| [MATCH48](R055_OP75_MATCH48_POST_20261231.md) | 10248, ispravan D4 | 0 | 4949,186 | 98/98 stavki |
| [UUID48](R055_OP75_UUID48_POST_20261231.md) | 10248 uz D4 verzije 10253 | 17 | 471,532 | ORIGINAL_WINDOWS_QUEUE_UUID_OR_COUNT |
| [MATCH53](R055_OP75_MATCH53_POST_20261231.md) | 10253, ispravan D4 | 0 | 4843,054 | 98/98 stavki |
| [UUID53](R055_OP75_UUID53_POST_20261231.md) | 10253 uz D4 verzije 10075 | 17 | 471,801 | ORIGINAL_WINDOWS_QUEUE_UUID_OR_COUNT |
| [DERIVED48](R055_OP75_DERIVED48_POST_20261231.md) | 10248, UUID ispravan, SHA-1 za CAB iz 10253 | 0 | 4849,595 | Prihvaćen izmenjeni D4 |
| [BASE48](R055_OP75_BASE48_POST_20261231.md) | 10248, originalni B52, samo metapodaci | 0 | 1331,553 | Dostupno 129, provereno 0 fajlova |
| [EMPTY75](R055_OP75_EMPTY75_POST_20261231.md) | 10075, bez fajlova u kešu | 0 | 1105,215 | 98 stavki nedostaje, dozvoljeno |
| [ACTIVE75](R055_OP75_ACTIVE75_POST_20261231.md) | 10075, aktivna lista sa SHA-1 iz 10248 | 17 | 1117,997 | CACHE_ACTIVE_FOREIGN_OR_CHANGED |
| [EMPTY48](R055_OP75_EMPTY48_POST_20261231.md) | 10248, bez fajlova u kešu | 0 | 1131,141 | 98 stavki nedostaje, dozvoljeno |
| [ACTIVE48](R055_OP75_ACTIVE48_POST_20261231.md) | 10248, aktivna lista sa SHA-1 iz 10253 | 17 | 1108,614 | CACHE_ACTIVE_FOREIGN_OR_CHANGED |
| [EMPTY53](R055_OP75_EMPTY53_POST_20261231.md) | 10253, bez fajlova u kešu | 0 | 1139,148 | 98 stavki nedostaje, dozvoljeno |
| [ACTIVE53](R055_OP75_ACTIVE53_POST_20261231.md) | 10253, aktivna lista sa SHA-1 iz 10075 | 17 | 1102,711 | CACHE_ACTIVE_FOREIGN_OR_CHANGED |
| [OFFICIAL48](R055_OP75_OFFICIAL48_POST_20261231.md) | 10248, promenjene obe liste, sačuvan katalog | 17 | 1107,054 | CACHE_LIVE_ORIGINAL_IDENTITY |
| [VENDOR48](R055_OP75_VENDOR48_POST_20261231.md) | 10248, prosleđen otisak ZIP-a verzije 10253 | 17 | 306,611 | CACHE_VENDOR_IDENTITY |
| [BYTES48](R055_OP75_BYTES48_POST_20261231.md) | CAB iz 10248 proveren za 10248 | 0 | 1125,874 | Proveren 1/1 fajl |
| [BYTES75](R055_OP75_BYTES75_POST_20261231.md) | CAB iz 10248 proveren za 10075 | 17 | 1095,536 | CACHE_SOURCE_SHA1 |
| [BYTES53](R055_OP75_BYTES53_POST_20261231.md) | CAB iz 10248 proveren za 10253 | 17 | 1106,721 | CACHE_SOURCE_SHA1 |
| [PLAN75](R055_OP75_PLAN75_POST_20261231.md) | CAB iz 10248 za 10075 bez FullHash | 0 | 1139,407 | Prihvaćeno bez čitanja sadržaja |

## Kod i ponovljivost

[OP72 v2 je ponovo sastavljen](R055_OP75_ASSEMBLE_POST_20261231.md) za 66,237 ms. Dobijeno je 226.862 B i 82/82 fajla, SHA-256 `F41734F002490B32A3D03C42F1F8278EFBB6C8A350C9713E7E8C72CC2AEAE91F`. [Tri izvorne liste](R055_OP75_INPUT_POST_20261231.md) su povezane sa [OP74](R055_OP74_Offline_10075_10248_20261231.md) i [OP73](R055_OP73_Offline_20261231.md). Svaka ima 98 parova naziva i otisaka koji odgovaraju sačuvanoj listi iz izrade. Originalni CAB iz OP14 je potvrđen prema B52 i ponovo posle čišćenja. SHA-256 je `59921DC4D900767DBF857B1CB63B361441B71765D8BC0886F6A0D9E795A0B400`.

[Pregled putanje u kodu](R055_OP75_TRACE_POST_20261231.md) razlikuje sledeće provere.

- Run.ps1 i kontroler OP46 ne zahtevaju oflajn režim pri pozivu inspektora. Za sedam proba pozvan je direktno neizmenjeni OP45 sa eksplicitnom listom i `-OfflineOnly`. Redovi 160–189 proveravaju lokalni unos i očekivani UUID. Oznaka `D4_DERIVED_NOT_INDEPENDENT` ostaje važna za tumačenje rezultata.
- Za preostalih 13 proba pozvan je neizmenjeni BlueLite_OP46_CacheSeed_v5.ps1 u režimu Windows Audit. Kontroler OP46 u redovima 89–98 za izabrani keš proverava originalni ZIP i podudaranje deskriptora konvertera. Za Build uključuje `-FullHash`. CacheSeed proverava katalog, stavke i opcione otiske fajlova u redovima 110–132, a prosleđene liste u redovima 160–180. Ograničenje putanje opcionog keša na `C:\work\_UUP\` ostaje u kodu.
- [Probni manifesti](R055_OP75_FIXTURE_POST_20261231.md) su odvojeni od stvarnog keša. Katalozi aplikacija korišćeni su kao ulaz za Windows Audit. Nije ispitan poseban režim Apps. Nije pokretan produkcijski kontroler, Seed, Bootstrap, konverter, Build, VM ni instalacija. Nema novog merenja ISO-a, prvog pokretanja ili zauzeća instaliranog sistema. Nije bilo preuzimanja UUP sadržaja, izmena registra ili slika.

## Ispravke u proveri

Prva priprema je spojila nazive MATCH i UUID zbog grupisanja izraza u PowerShellu. Ista greška u prvobitnoj proveri dala je pogrešnu potvrdu rasporeda. Zapisi [FIX75](R055_OP75_FIX75_POST_20261231.md), [FIX48](R055_OP75_FIX48_POST_20261231.md) i [FIX53](R055_OP75_FIX53_POST_20261231.md) zamenjuju taj deo zapisa LAY. Sedam zasebnih putanja i 94/94 fajla u svakoj potvrđeni su pre prvog testa.

U UUID75 je prva provera očekivala da direktorijum BlueLite_Work ne postoji. OP45 ga pravi u redu 45. Nezavisna provera postojećeg rezultata potvrdila je prazan direktorijum, bez formiranog sadržaja ili poziva Factory. Test nije ponavljan.

## Dokazi i čišćenje

[Arhiva](R055_OP75_ARCHIVE_POST_20261231.md) u `C:\work\_UUP\UUP-history\R055_OP75` ima 263 proverene stavke, od čega 106 fajlova sa dokazima i 157 zapisa dnevnika zaključno sa ARCHIVE PRE. Tabela je u Journal/MATRIX.json. Potpuni dnevnik je u `C:\work\logs\R055_20261121\OP75_20261231`.

| Fajl | B | SHA-256 |
|---|---:|---|
| OP75-Identity-QA.zip | 237.253 | `C0966630D704FC03866FE46B90C49941FA6321E16AF485B49D5DD9BE2D3A442A` |
| OP75-Identity-QA.csv | 63.279 | `C77F59FB504A97ED13F778E45377A1C345A9872CE166C949FFD64307C863CBAA` |

[Popis](R055_OP75_FREEZE_POST_20261231.md) je odgovarao celom porastu u temp. [Uklonjen je 1.471 privremeni fajl](R055_OP75_CLOSE_POST_20261231.md), ukupno 22.688.074 B, 92 poddirektorijuma i prazan koreni direktorijum. Posle toga je temp ponovo imao 112.006.013.141 B, C:\work 165.990.253.701 B, a slobodan prostor na C bio je 121.351.544.832 B. Aktivnih montiranih slika je 0. OP63 je ugašen. Originalni ZIP-ovi, keš i liste su sačuvani.

## Sledeći korak

Po [aktivnom checkpointu](../../../BlueLite_Current_Status.md) pripremiti odvojenu verziju provere koja pre formiranja radnog sadržaja poredi sve parove naziva i otisaka iz lokalne D4 liste sa nezavisnom evidencijom izabranog izvora, kada ona postoji. Odvojiti potvrđeno podudaranje, neslaganje i odsustvo nezavisne evidencije. Zadržati mogućnost rada sa svežim izvorom bez obaveznog keša.
