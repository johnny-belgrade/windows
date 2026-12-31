# BlueLite PRE_MAX · R055 OP72 · 31.12.2026.

**Ponovljivost interne arhive je potvrđena.** Dve nezavisne probe u PowerShellu 7.7.1 x64 na .NET 11.0.1 dale su isti sadržaj i svih **226.862 bajta** se poklapa. [Nezavisna provera](R055_OP72_IDENTICAL_POST_20261231.md) obuhvata poređenje svakog bajta, svih 82 komprimovana zapisa i otisaka raspakovanih fajlova.

SHA-256 obe arhive je `F41734F002490B32A3D03C42F1F8278EFBB6C8A350C9713E7E8C72CC2AEAE91F`.

[Interna PS7 skripta v2](https://github.com/johnny-belgrade/windows/blob/3cb87fc438b63248e38a8ba8de83bc4d1168c8cc/development/UUP_WORKSPACE/R055/OP72/Assemble-OP72-v2.ps1) · [60 poređenja posle raspakivanja](https://github.com/johnny-belgrade/windows/blob/c0966c05a49b38c14ecdb2769caa9d51dd0cb833/development/UUP_WORKSPACE/R055/OP72/OP72-Cases.csv) · [Ulazni podaci OP71](R055_OP71_Dispatch_20261230.md) · [Aktivni status](../../../BlueLite_Current_Status.md)

## Prva razlika i ispravka

| Proba | Način upisa | ZIP u bajtovima | Vreme sklapanja |
|---|---|---:|---:|
| [A](R055_OP72_BUILDA_POST_20261231.md) | Direktno kopiranje toka | 226.865 | 67,993 ms |
| [B](R055_OP72_BUILDB_POST_20261231.md) | Čitanje unapred, upis celog fajla | 226.862 | 68,969 ms |
| [A2](R055_OP72_BUILDA2_POST_20261231.md) | Čitanje jednog fajla do kraja, jedan upis | 226.862 | 62,786 ms |
| [B2](R055_OP72_BUILDB2_POST_20261231.md) | Obrnuto čitanje svih ulaza u memoriju, upis po fajlu | 226.862 | 64,566 ms |

[Prva provera](R055_OP72_COMPARE_POST_20261231.md) je otkrila razliku od tri bajta. Svi raspakovani fajlovi, CRC, redosled i vremenske oznake bili su isti. Komprimovani BlueLite_OP44_ContextDelta_v1.json zauzimao je 12.506 prema 12.504 B, a FinalWim.ps1 12.700 prema 12.699 B. [Kontrolna proba u memoriji](R055_OP72_ENCODE_POST_20261231.md) reprodukovala je oba otiska promenom granica upisa u Deflate.

U v2 svaka metoda prosleđuje kompresoru ceo fajl u jednom pozivu. Metoda B2 zatvara sve izvorne arhive pre početka upisa. Redosled putanja je ordinalan. Vremenska oznaka svakog ZIP zapisa je fiksirana na 30.12.2026. u 00:00, atribut fajla je 32, a kompresija Optimal. Ulazni fajlovi ostaju neizmenjeni. Test važi za navedeno Windows i .NET okruženje. Druga verzija kompresora može dati drugačije bajtove.

Vremena uključuju proveru ulaznih arhiva, čitanje, kompresiju i završetak upisa. Svaka varijanta je merena jednom. Ovi rezultati ne opisuju brzinu izrade ISO-a ili podizanja sistema.

## Šta se nalazi u kandidatu

[Mapa izvora](R055_OP72_INPUT_POST_20261231.md) sadrži 78 identičnih fajlova iz RC6.4 i četiri proverene zamene. FinalWim.ps1 je iz OP68, Engine/BlueLite_Package_SHA256.txt iz OP69, a Run.ps1 i SHA256SUMS.txt iz OP71. Raspakovani paket ima 679.253 B. U odnosu na raniji ZIP RC6.4 od 224.320 B probna arhiva je veća za 2.542 B.

- Obe kopije imaju svih 82 očekivane putanje i sadržaje. Spoljašnji manifest potvrđuje 81/81, unutrašnji 73/73.
- [PS7 provera](R055_OP72_SYNTAX_POST_20261231.md) je parsirala svih 55 PowerShell izvora u svakoj kopiji bez sintaksnih grešaka.
- Kandidat ne sadrži originalni UUP ZIP, probne skripte, dodatne kontrolne fajlove ni dnevnike. Proba dodaje UUP izvor tek po raspakivanju paketa.

## Ponašanje posle raspakivanja

| Izvor | Arhiva | Raspakivanje sa proverom | Čista kopija | Kopija sa viškom |
|---|---|---:|---:|---:|
| [26300.10075](R055_OP72_LAY75_POST_20261231.md) | A2 | 66,059 ms | [10/10](R055_OP72_CLEAN75_POST_20261231.md) | [10/10](R055_OP72_EXTRA75_POST_20261231.md) |
| [26300.10248](R055_OP72_LAY48_POST_20261231.md) | B2 | 67,518 ms | [10/10](R055_OP72_CLEAN48_POST_20261231.md) | [10/10](R055_OP72_EXTRA48_POST_20261231.md) |
| [26300.10253](R055_OP72_LAY53_POST_20261231.md) | A2 | 70,518 ms | [10/10](R055_OP72_CLEAN53_POST_20261231.md) | [10/10](R055_OP72_EXTRA53_POST_20261231.md) |

U svakoj čistoj kopiji proverena su 94 fajla od ukupno 705.589 B, uključujući 11 originalnih UUP članova i odgovarajući ZIP. Svih [60 odluka i odredišta](R055_OP72_MATRIX_POST_20261231.md) poklapa se sa OP71. Ponovljeni su u novom procesu obrnutim redosledom. Za pripremu izvora 15 ispravnih poziva zadržalo je argumente, a svih 15 proba sa dodatnim fajlom zaustavljeno je na očekivanoj putanji. Na 10253 dodatni fajl bio je skriven. Svih 30 proba medija zadržalo je argumente.

Test je beležio argumente bez pozivanja narednih programa. Nije bilo pokretanja konvertera, pravljenja ili montiranja slika, instalacije, novog preuzimanja ili promene VM. Ponašanje WSearch posle servisiranja i veličina instaliranog sistema ostaju otvoreni. [Merenja Setup-a i desktopa](R055_OP64_10253_Timings_20261229.md) i dalje se odnose na RC6.4.

## Dokazi i prostor

[Arhiva dokaza](R055_OP72_ARCHIVE_POST_20261231.md) `C:\work\_UUP\UUP-history\R055_OP72\OP72-Repro-QA.zip` sadrži 106 potvrđenih stavki do INVENTORY, bez ugnežđenih ZIP-ova. Veličina je 130.009 B. SHA-256 je `1EFF22317892EE657E8E02E20C0146D5D2FC4862BDBDC91E851BFBBBCB97E497`. Prateći OP72-Repro-QA.csv ima SHA-256 `D3B8CCDB6F6958129AC5DBD08FECA601310845A7FD782540B84241284D2DCA01`. Dnevnik je u `C:\work\logs\R055_20261121\OP72_20261231`.

Za obnovu rezultata koristi se Methods/Assemble-OP72-v2.ps1 iz arhive dokaza. SHA-256 skripte je `F16A79D0978A319A791E96F6698DC4954181C342B8B7DD4367008D6ED7E73F38`. Parametar SourceRoot upućuje na `C:\work\_UUP`, Scratch na nov zaseban probni direktorijum, a Mode A ili B bira način sklapanja. Skripta traži tačne četiri arhive i odbija prepisivanje fajla.

[Popis](R055_OP72_INVENTORY_POST_20261231.md) i [provera čišćenja](R055_OP72_CLOSE_POST_20261231.md) potvrđuju uklanjanje 293 probna fajla od 3.053.148 B, uključujući sve četiri probne arhive. Nakon čišćenja temp je na početnih 112.006.013.141 B, C:\work na 165.988.244.736 B, a na C je slobodno 121.349.193.728 B. Nema montiranih slika. OP63 je ugašen. RC6.4 ostaje postojeće izdanje.

**ONE NEXT** · Proveriti stvarnu vanmrežnu analizu izvora za 26300.10253 koristeći potvrđenu lokalnu D4 listu i ponovo sklopljeni kandidat. Prvo proveriti putanju izvršenja i identitet izvora. Dozvoliti samo analizu bez mreže, konverzije, servisiranja, instalacije ili isporuke ZIP-a.
