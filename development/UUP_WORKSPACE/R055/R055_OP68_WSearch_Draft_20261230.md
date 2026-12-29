# BlueLite PRE_MAX · OP68 · WSearch u radnoj kopiji FinalWim.ps1

30.12.2026. · RC6.4 · PowerShell 7.7.1 x64

**Prošlo je 48 od 48 različitih testova.** Na izdvojenom kodu iz radne kopije provereni su profil, identitet slike, putanja ključa, tip vrednosti, prijava greške i ponovno čitanje. Sve testirane naredbe za ostale servise ostale su jednake izvornim. Isporučeni RC6.4 i tri izvorna direktorijuma ostali su neizmenjeni.

[Predlog izmene](https://github.com/johnny-belgrade/windows/blob/8e90239d3e3a9c9e38c134d766096f649dc0cbb9/development/UUP_WORKSPACE/R055/OP68/WSearch-OP68.patch) · [Test-OP68.ps1](https://github.com/johnny-belgrade/windows/blob/8cc492da6b94ce7308ed696f6d92f7dbf8e2a88a/development/UUP_WORKSPACE/R055/OP68/Test-OP68.ps1) · [OP68-Cases.csv](https://github.com/johnny-belgrade/windows/blob/272679e4e489e26f6891f58e714e92d7cdeb90c4/development/UUP_WORKSPACE/R055/OP68/OP68-Cases.csv) · [Dokazi sa stvarnih kopija SYSTEM iz OP67](R055_OP67_WSearch_Copies_20261229.md)

## Šta je promenjeno

[Izvorni kod](R055_OP68_TRACE_POST_20261230.md) uključuje WSearch u zajedničku petlju. U toj petlji provera koristi staro ime SYSTEM košnice, dok pomoćne funkcije učitavaju podatke pod jedinstvenim imenom za konkretan pokušaj. Zbog toga se upis može preskočiti bez potvrde ishoda.

1. [Radna kopija](R055_OP68_DRAFT_POST_20261230.md) odvaja samo WSearch iz te petlje. Vrednost 0 preskače promenu. Vrednost 1 uključuje proveru. Izostavljen ključ zadržava postojeću podrazumevanu vrednost 1. Prazna, tekstualna i druga nedozvoljena podešavanja zaustavljaju postupak.
2. Grana proverava porodicu 26300 i pozitivnu reviziju prema identitetu WIM-a i podacima iz SOFTWARE. Provera štiti i ime pokušaja, Current, Default i stvarnu putanju WSearch. Novi prekidač DwordOnly zahteva jednu vrednost tipa REG_DWORD. Ostali pozivaoci zadržavaju postojeće čitanje.
3. Za Start 2 ili 3 predviđen je jedan upis vrednosti 4. Ako je Start već 4, nema upisa. Obavezno je novo čitanje pre prijave uspeha. Ostala petlja i grana DoSvc nisu menjane. Otvorena odstupanja SysMain, DiagTrack, dmwappushservice, WerSvc i MapsBroker ostaju za odvojenu procenu.
4. [Nezavisno primenjen patch](R055_OP68_DIFF_POST_20261230.md) ponovo je dao isti SHA-256 radne kopije. Od 668 redova originala, 666 je sačuvano doslovno. Izmenjena su dva postojeća reda, a konačan broj redova je 707.

## Rezultati i granice testa

| Grupa | Slučajevi | Rezultat |
|---|---:|---|
| [Profil i identitet](R055_OP68_PROFILE_POST_20261230.md) | 11/11 | Podešavanja za 10075, 10248 i 10253, postojeći Start 4, ručni start, isključena opcija, izostavljena opcija, drugi kontrolni skup, decimalni format i sintetička revizija |
| [Očekivane greške](R055_OP68_FAILURE_POST_20261230.md) | 21/21 | 17 zaustavljanja pre upisa. Četiri su obuhvatila odbijen upis, staru vrednost, izgubljeno očitavanje ili pogrešan tip nakon upisa |
| [Ostali servisi](R055_OP68_PARITY_POST_20261230.md) | 16/16 | Isti redosled upita, putanje i vrednosti za dve vrednosti svake od opcija WSearch, SysMain i DoSvc, uz dva ishoda provere postojanja |
| [Zajednička provera](R055_OP68_MATRIX_POST_20261230.md) | 48/48 | Isti rezultati u zasebnim i zajedničkim prolazima u oba redosleda. Svako polje CSV-a provereno u novom PS7 procesu |

Test pokreće konkretne funkcije i izdvojene delove obe skripte. Četiri mesta na kojima bi bio pozvan reg.exe zamenjena su u memoriji kontrolisanom simulacijom. Rezultati sa sintetičkom revizijom ne potvrđuju rad na budućem izdanju. U OP67 su proverene stvarne kopije SYSTEM uz poseban adapter. Puna produkcijska skripta, Windows servicing, instalacija i pretraga na desktopu nisu pokrenuti u OP68. Nema novog merenja vremena podizanja, veličine ISO-a ili zauzeća posle instalacije.

## Zavisnosti paketa i reprodukcija

[Pregled paketa](R055_OP68_BINDINGS_POST_20261230.md) i [nezavisna provera sadržaja](R055_OP68_CHAIN_POST_20261230.md) potvrdili su tri veze. Engine/BlueLite_Package_SHA256.txt sadrži otisak FinalWim.ps1. SHA256SUMS.txt sadrži otisak iste skripte i samog unutrašnjeg manifesta. Redosled pripreme kopije mora da prati te veze. Run.ps1 i BlueLite_Preflight.ps1 čitaju odgovarajuće manifeste.

| Fajl | SHA-256 |
|---|---|
| Original.ps1 | `10089D4CEE4A8E74AC4EB441AB97D8C197193FE360B6E0901E34A54CFF74E2A2` |
| FinalWim.ps1 u nacrtu | `6EC271BF19E00F4AC2C6F79CFE3C0FED4C4A8CFADB66B4BE77FB3A8F33389261` |
| WSearch-OP68.patch | `13B34CBDA99411ED53B15F26C5D349BD9DEB189F04CB435F6AE43D6F57009E9B` |
| Test-OP68.ps1 | `81AF6752E701558576B561212EF03E8C4EB7C21C05FFCED891A885643118F2E4` |
| OP68-Cases.csv | `05EB93C731C9BA106F8116BFF0BC7109C60C6953FFE6F73F98D9DF4652E86707` |

[Lokalna arhiva](R055_OP68_ARCHIVE_POST_20261230.md) je `C:\work\_UUP\UUP-history\R055_OP68\OP68-WSearch-QA.zip`. Sadrži 64 proverene stavke kroz CHAIN, ukupno 59.776 B u arhivi. SHA-256 je `E36754FC81FEB75D04C776B15558ED180020B2407AF5CB1D9AC9AEAC07F1BE5E`. Prateći indeks je OP68-WSearch-QA.csv. Kompletan dnevnik je u `C:\work\logs\R055_20261121\OP68_20261230`.

Za ponovnu proveru u izdvojenom direktorijumu koristiti tačne bajtove Original.ps1, FinalWim.ps1, BlueLite_Profile.ini i Test-OP68.ps1 iz arhive. Skripta za proveru poredi SHA-256 pre testa. Pokreće se samo test.

```powershell
& 'C:\Program Files\PowerShell\7\pwsh.exe' -NoProfile -NonInteractive -File .\Test-OP68.ps1 -SourceFile .\Original.ps1 -Candidate .\FinalWim.ps1 -ProfilePath .\BlueLite_Profile.ini -Suite All
```

## Prostor na disku

[Čišćenje](R055_OP68_CLOSE_POST_20261230.md) je uklonilo šest radnih fajlova od 116.664 B i prazan direktorijum OP68. Temp se vratio na [početnih](R055_OP68_GATE_POST_20261230.md) 112.006.013.141 B. Posle čišćenja u C:\work je bilo 165.986.458.795 B, a na C slobodno 122.311.987.200 B. VM OP63 je ugašen i nema aktivnih montiranih slika.

**ONE NEXT** · U zasebnoj radnoj kopiji strukture paketa proveriti oba manifesta, sve članove i odbijanje zastarelog otiska ili promenjenog probnog fajla. Bez menjanja originala, pokretanja konvertera, učitavanja košnica, izrade ISO-a ili objave novog ZIP-a.
