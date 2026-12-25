# BlueLite RC6.1 · Izvori za 26300.10248 · 25.12.2026.

Provereno je svih **129 jedinstvenih datoteka** za Professional x64 en-US. Ukupno imaju **9.066.284.266 B** (9,066 GB ili 8,444 GiB). B52 upućuje na fizičke datoteke u OP14. Novi prenos sadržaja nije bio potreban. KB5135566 zauzima 53,24% ulaznih bajtova. Veličina paketa ažuriranja ne predstavlja očekivani dobitak na ISO slici.

| Ulaz | Fajlova | Bajtova |
|---|---:|---:|
| Samo Windows | 97 | 8.950.517.414 |
| Samo AppX | 31 | 112.616.297 |
| Zajednički ulaz | 1 | 3.150.555 |
| Ukupno | 129 | 9.066.284.266 |
| Odvojeno, alati konvertera | 2 | 2.271.590 |
| Odvojeno, B571 | 97 | 732.336 |

## Trajanje provera

| Merenje | Sekundi | MB/s |
|---|---:|---:|
| SHA‑1 prema izvoru | 17,758 | 510,55 |
| SHA‑256 prema OP57 u novom procesu | 9,004 | 1006,93 |

Protok je količnik ukupnih bajtova i trajanja prolaza. Sistemski keš može ubrzati drugi prolaz. Vremena po fajlu obuhvataju pristup metapodacima i računanje SHA‑1. Brzina mreže nije merena. [Provera izvora](R055_OP58_INPUT_POST_20261225.md) · [Predprovera u PS7](R055_OP58_CHECK_POST_20261225.md).

## Ranija merenja na 26300.10248

| Merenje | RC3 | RC4 |
|---|---:|---:|
| Od potvrde izbora diska do pokretanja Explorera | 216,706 s | 216,083 s |
| Od poslednjeg pokretanja OS‑a do Explorera | 33,014 s | 30,857 s |
| Rano zauzeće C uz rezervisani prostor | 22.912.942.080 B | 22.925.377.536 B |

Po jedan pokušaj uz klasični Setup. Prvi proces Explorer može biti pokrenut pre nego što korisnik dobije radnu površinu. Za RC4 je izmeren transportni ISO od 5.226.952.704 B. Prvi potvrđeni prikaz izbora jezika bio je do 12,119 s na BIOS‑u i do 12,133 s na UEFI‑ju. [Provera vremena i prethodnih rezultata](R055_OP58_METRICS_POST_20261225.md).

U trenutku provere ulaza za RC6.1 još nije pokrenut Build. Veličina WIM‑a pre i posle obrade, ušteda, ISO, trajanje konverzije, instalacija, ponovljena podizanja i konačno zauzeće ostaju otvoreni.

## Pojedinačna merenja po opadajućoj veličini

| # | Grupa | Fajl | Bajtova | ms | SHA‑1 |
|---:|---|---|---:|---:|---|
| 1 | Windows | `Windows11.0-KB5135566-x64.msu` | 4826923647 | 8923,378 | `3252A3D27B5F97CC344B68F79473BC2E82CAC65D` |
| 2 | Windows | `Microsoft-Windows-Client-Desktop-Required-Package.ESD` | 814894129 | 1586,303 | `74CD7DC782926A4BCE55345D8E28F8FF3F8568FE` |
| 3 | Windows | `professional_en-us.esd` | 553783259 | 1126,489 | `98014C58AFBD29A57AED4F5EB6819F5CC5BCE4A4` |
| 4 | Windows | `Windows11.0-KB5043080-x64.msu` | 533761740 | 973,019 | `953449672073F8FB99BADB4CC6D5D7849B9C83E8` |
| 5 | Windows | `Microsoft-Windows-Client-Features-Package.ESD` | 262234048 | 479,583 | `331FBD10A4A094EAFEDF3E8E2C0B8FF91E265B28` |
| 6 | Windows | `Windows11.0-KB5135568-x64.cab` | 213942192 | 762,019 | `F36D5455EB0184D862243EF2F27BE32AE2405886` |
| 7 | Windows | `Microsoft-Edge-WebView-FOD-Package-amd64.cab` | 203324927 | 412,758 | `5C1606450519A7BE2C7EF34CBAC017623C78E0D2` |
| 8 | Windows | `Microsoft-Windows-Client-Desktop-Required-WOW64-Package.ESD` | 196084750 | 352,459 | `AAE799D12C95631C2FB71DF93BD61F326F29F865` |
| 9 | Windows | `Edge.wim` | 180196966 | 354,421 | `1F0BEA8F9544226697BB7E43E026EE5E7812FE10` |
| 10 | Windows | `Microsoft-Win4-Feature.ESD` | 169257884 | 322,039 | `6E1792CCA7BDC69630864F507184167D1C1C2F0C` |
| 11 | Windows | `Microsoft-Windows-EditionPack-Professional-Package.ESD` | 154687954 | 301,883 | `57FA709C95CCAF3A63ECBD30BC519DD4F81B98FB` |
| 12 | Windows | `Windows11.0-KB5137299-x64-NDP481.cab` | 106487352 | 201,839 | `3713B1ADD8E422F548A8AD47E75862B49760C06A` |
| 13 | Windows | `Microsoft-Windows-Client-Features-WOW64-Package.ESD` | 85948360 | 222,365 | `D2CE2143500BE7A2F37327FED6E9E3E888023233` |
| 14 | Windows | `Microsoft-Windows-LanguageFeatures-Speech-en-us-Package-amd64.cab` | 64398391 | 108,528 | `11524FD75511396F81A33FF251F446EE2E9720EA` |
| 15 | Windows | `Microsoft-Windows-Hello-Face-Package-amd64.cab` | 60031063 | 164,126 | `88AAD713D7C78DE3EC3FADBAA5C1040217925EB9` |
| 16 | Apps | `AppInstaller_x64.msix` | 59212375 | 111,368 | `FB1D71B4D02A472A6EDEB231E5C245234BFEFD4D` |
| 17 | Windows | `Microsoft-Windows-EditionSpecific-Professional-Package.ESD` | 57745203 | 96,079 | `A2BABB91A6EDDF4A1CA5C51477D7E0FFAD2B9F77` |
| 18 | Windows | `Microsoft-Windows-Not-Supported-On-LTSB-Package.ESD` | 56595052 | 129,238 | `424B9AC704521B4780DDDAFC43FE6C0D939B205E` |
| 19 | Windows | `Microsoft-Windows-LanguageFeatures-TextToSpeech-en-us-Package-amd64.cab` | 50181800 | 123,355 | `A5F2DD065B4ADC32DBBD867AC6CF28BD09FE2870` |
| 20 | Windows | `Microsoft-Windows-SenseClient-Fod-Package-amd64.cab` | 49596355 | 90,884 | `46B06FEC848A42656FBC0825AEB8A2364D41A1C1` |
| 21 | Windows | `Microsoft-Win4-WOW64-Feature.ESD` | 43467782 | 85,525 | `32E5E6957BEBA626D70366ADD4BC60C7219A4BB5` |
| 22 | Windows | `HyperV-OptionalFeature-VirtualMachinePlatform-Client-Disabled-FOD-Package-amd64.cab` | 28647459 | 56,994 | `1EB80D9C5882C3B049FC7974769C410006187265` |
| 23 | Windows | `Microsoft-Windows-RegulatedPackages-Package.ESD` | 24731254 | 45,731 | `E7EF04672D884E96240E91A435B2317F62FCB4E7` |
| 24 | Windows | `Microsoft-Windows-LanguageFeatures-Basic-en-us-Package-amd64.cab` | 22318540 | 39,767 | `75C9004E1C26FAFE58E5B0EDFE1CF54210D8EFE5` |
| 25 | Windows | `Microsoft-Windows-RegulatedPackages-WOW64-Package.ESD` | 20029489 | 40,307 | `46B642B5A86044CAF3ABB84BA2373C3521949A9D` |
| 26 | Windows | `Microsoft-Windows-Client-LanguagePack-Package-amd64-en-us.esd` | 19463948 | 116,190 | `29CD661E07E0FC670590577F8B51E982A6F3E77B` |
| 27 | Windows | `Windows11.0-KB5135609-x64.cab` | 19439165 | 35,975 | `86CFE8D10426BA6775D561349D16C0D688273B7E` |
| 28 | Windows | `Microsoft-Windows-LanguageFeatures-Handwriting-en-us-Package-amd64.cab` | 12582903 | 21,977 | `AA7F92C061A2117D0A240030B70A71D73729AF63` |
| 29 | Windows | `DesktopDeployment.cab` | 11748536 | 22,759 | `F824463BB1C8B15FD48DE303F4C1BAD1AF1CEB1B` |
| 30 | Windows | `Microsoft-Windows-MediaPlayer-Package-amd64.cab` | 9742107 | 27,003 | `1813F1B75A98D5A4BEA71B89BB8337791052D860` |
| 31 | Apps | `LightboxApp_24.24010.29003.0_x64_Release_Inbox.msix` | 9116608 | 21,846 | `66D6BBEE6E5C778F2370D479B440F3AAA703B343` |
| 32 | Windows | `Microsoft-Windows-Required-ShellExperiences-Desktop-Package.ESD` | 8187174 | 16,195 | `60586534139DDFC9C8E1ED58B8B828D525D6A6B2` |
| 33 | Windows | `Microsoft-Windows-EditionPack-Professional-WOW64-Package.ESD` | 7818450 | 15,620 | `0AFEEE4923C5FD6DA425E465B900011CFC865484` |
| 34 | Apps | `Calculator_11.2311.0.0_x64.msix` | 7386014 | 15,137 | `9BC2F981A1A9FABCDC92BC9E09BEF6E3547A74BE` |
| 35 | Apps | `Microsoft.SecHealthUI_8wekyb3d8bbwe.appx` | 7351595 | 15,818 | `81E1DA943D518A7EDDC92FA1BC572B42AA458E28` |
| 36 | Apps | `Microsoft.VCLibs.x64.14.00.Desktop.appx` | 6638831 | 19,715 | `9C0F20CDA41ECEEA9989F9A0C0999D82B7C05F19` |
| 37 | Windows | `Microsoft-Windows-TabletPCMath-Package-amd64.cab` | 5881935 | 11,475 | `23EB742D0247514E682A449F71A5EC30434CBD16` |
| 38 | Windows | `Microsoft-Windows-DirectoryServices-ADAM-Client-FOD-Package-amd64.cab` | 5553873 | 11,298 | `4D5DEA47CC956119062E1C22484763DB2283B10B` |
| 39 | Windows | `Microsoft-Windows-Kernel-LA57-FoD-Package-amd64.cab` | 5348287 | 10,642 | `7CB6227C29E5C0B36051DD5C6F97A9927D65F477` |
| 40 | Apps | `Microsoft.NET.Native.Framework.x64.2.2.appx` | 5204216 | 9,419 | `612AD442B8740F4C57B8C84E6BF465BA4699118C` |
| 41 | Apps | `Microsoft.UI.Xaml.x64.2.8.appx` | 5121145 | 15,126 | `A5FA9D96FE72D5CD885DAB0B6F50A44CA82949A6` |
| 42 | Windows | `Microsoft-Windows-MediaPlayer-Package-wow64.cab` | 4627167 | 14,073 | `F8D47B5A7C1AF3AEE6086BB524614B1338959346` |
| 43 | Apps | `NotepadApp_11.2312.18.0_x64.msix` | 4573831 | 13,437 | `720E097C5ECF396A2D13D2EB29E5A3AEA0DB3D4E` |
| 44 | Apps | `AppInstaller_x64_stub.msix` | 4214695 | 9,968 | `E1CA4009E2B12BD76D32959D7F3759C4D0BA9007` |
| 45 | Windows | `Microsoft-OneCore-ApplicationModel-Sync-Desktop-FOD-Package-amd64.cab` | 3923301 | 9,609 | `9D6F0912250753744696DDAC860189DABB0C69E8` |
| 46 | Windows | `Microsoft-Windows-Wifi-Client-Intel-Netwtw10-FOD-Package-amd64.cab` | 3462938 | 7,515 | `3D76B98D75584C8D5A8FEDD2C2F17DA792BC4C25` |
| 47 | Windows | `Microsoft-Windows-Wifi-Client-Intel-Netwtw02-FOD-Package-amd64.cab` | 3199743 | 6,099 | `4D32EFCE9427B45986F896B9E1C0CE1B181777FA` |
| 48 | Obe | `ece31378-7abf-486e-8e0a-22629c1b9982.AggregatedMetadata.cab` | 3150555 | 6,997 | `93D009371F97044372C77879DA4D20AAABB64741` |
| 49 | Windows | `Microsoft-Windows-Wifi-Client-Intel-Netwtw08-FOD-Package-amd64.cab` | 2910096 | 6,758 | `C6E39E9BAA9437B133F6349753903444FAF9AD4F` |
| 50 | Windows | `Microsoft-Windows-Wifi-Client-Intel-Netwtw06-FOD-Package-amd64.cab` | 2693864 | 5,353 | `1B9BC5F043F482F9D41A2A032F971F81D95BFCBF` |
| 51 | Windows | `Microsoft-Windows-Wifi-Client-Realtek-Rtwlane-FOD-Package-amd64.cab` | 2635715 | 5,459 | `42000D25BC84FFF913EA42223C4645CB58281DFD` |
| 52 | Windows | `Microsoft-Windows-Wifi-Client-Intel-Netwtw04-FOD-Package-amd64.cab` | 2559178 | 5,615 | `46E7BDF5BC1F86028808AE8BEC1B71D01A48F7C5` |
| 53 | Windows | `Microsoft-Windows-Wifi-Client-Intel-Netwsw00-FOD-Package-amd64.cab` | 2346912 | 5,806 | `02CC768E82EA92EE047DED2253718EC90EFD18B8` |
| 54 | Windows | `Microsoft-Windows-Wifi-Client-Intel-Netwew01-FOD-Package-amd64.cab` | 2286079 | 5,574 | `9C4347E6B5D4CB81D688BCBA371A6CDA725EC586` |
| 55 | Windows | `Microsoft-Windows-Wifi-Client-Intel-Netwew00-FOD-Package-amd64.cab` | 2276799 | 9,039 | `7A25092A1DD42CB0F5C01DC894B9887881AC41CE` |
| 56 | Windows | `Microsoft-Windows-Wifi-Client-Realtek-Rtwlane01-FOD-Package-amd64.cab` | 2083445 | 12,062 | `89C380ED6327940EB143365E88F8B95B97D1C1F0` |
| 57 | Windows | `Microsoft-Windows-Wifi-Client-Broadcom-Bcmwl63a-FOD-Package-amd64.cab` | 2076398 | 6,533 | `32457A02DD31B85A5328A886F1D848AF8375552B` |
| 58 | Windows | `OpenSSH-Client-Package-amd64.cab` | 2014456 | 6,306 | `5B9A45036782840CC4359985CF48E6EC39AA43AB` |
| 59 | Windows | `Microsoft-Windows-Wifi-Client-Intel-Netwns64-FOD-Package-amd64.cab` | 2002506 | 3,895 | `B29BA1AB7048BF65A53AB5F88DB15D01FDF68137` |
| 60 | Windows | `Microsoft-Windows-Wifi-Client-Intel-Netwlv64-FOD-Package-amd64.cab` | 1856698 | 4,627 | `0D9B26B788A255C6CDE3CF62B26F59D6033EE011` |
| 61 | Windows | `Microsoft-Windows-Wifi-Client-Intel-Netwbw02-FOD-Package-amd64.cab` | 1809361 | 3,347 | `A781EBBDFD7FF54243760D29F34C31436C86FB25` |
| 62 | Windows | `Microsoft-Windows-Wifi-Client-Qualcomm-Qcamain10x64-FOD-Package-amd64.cab` | 1704337 | 5,266 | `86AE4BD602CFD702E1AFBD8B7B3866018D3EB2CD` |
| 63 | Windows | `Microsoft-Windows-Required-ShellExperiences-Desktop-WOW64-Package.ESD` | 1653068 | 3,528 | `B8DBDF7E6D113995B799B84159AEB2ACAAB4DC74` |
| 64 | Apps | `LightboxApp_24.24010.29003.0_scale-400.msix` | 1317078 | 3,363 | `F5F2C52F8F3958CA88D32AD1305AA224C35EC997` |
| 65 | Windows | `Microsoft-Windows-Wifi-Client-Broadcom-Bcmwl63al-FOD-Package-amd64.cab` | 1211535 | 2,834 | `9035BE6A6AAE5BC4AE88C7B3EB4112116BF40D32` |
| 66 | Windows | `Microsoft-Windows-Wifi-Client-Realtek-Rtwlane13-FOD-Package-amd64.cab` | 1210640 | 2,363 | `6A42660C9CE450DD57F6AB00255E6C80052E4DD9` |
| 67 | Windows | `Microsoft-Windows-Wifi-Client-Ralink-Netr28x-FOD-Package-amd64.cab` | 1148815 | 2,289 | `24F807A93FD96676511FE8652444C806089C9A91` |
| 68 | Windows | `Microsoft-Windows-PowerShell-ISE-FOD-Package-amd64.cab` | 1117140 | 2,870 | `06A40C6F0458E5978D4799CAE6AC28727DB86852` |
| 69 | Windows | `Microsoft-Windows-Wifi-Client-Qualcomm-Athwnx-FOD-Package-amd64.cab` | 1043468 | 4,503 | `E6C7130AD50EBBAB2BC9CB03710F10D466C0FCEB` |
| 70 | Windows | `Microsoft-Windows-Wifi-Client-Broadcom-Bcmpciedhd63-FOD-Package-amd64.cab` | 1042655 | 4,449 | `DA9AFB3F683A8622CA7A09235F08DE0F1015C6FF` |
| 71 | Windows | `Microsoft-Windows-Wifi-Client-Qualcomm-Athw8x-FOD-Package-amd64.cab` | 1030738 | 1,844 | `13F5F939729BEA639D6D41FB17A2D181CE65FC50` |
| 72 | Windows | `Microsoft-Windows-EnterpriseClientSync-Host-FOD-Package-amd64.cab` | 953267 | 2,821 | `7A8F4FEB2B12C01DCDC86C0F972D0FC348C71B87` |
| 73 | Windows | `Microsoft-Windows-TerminalServices-AppServer-Client-FOD-Package-amd64.cab` | 952264 | 7,578 | `EC0206F05DA1F813EFCC175D7AB06D4E3A6516F4` |
| 74 | Apps | `Microsoft.VCLibs.x64.14.00.appx` | 859530 | 3,293 | `6E15245AED25EE83B027521F9CF9EA812C9D016D` |
| 75 | Windows | `Microsoft-Windows-Wifi-Client-Marvel-Mrvlpcie8897-FOD-Package-amd64.cab` | 621298 | 1,693 | `1D0C30F79D1130ECCADCA68956B35E7BE7C60E42` |
| 76 | Windows | `Microsoft-Windows-FoDMetadata-Package.cab` | 575962 | 2,020 | `E0242D9397498D8A4395DDB0478CA117427AB623` |
| 77 | Windows | `Microsoft-OneCore-DirectX-Database-FOD-Package-amd64.cab` | 543454 | 1,518 | `5F1CE9C14062CE3DBE44355E34846F600CB2CF3D` |
| 78 | Windows | `Microsoft-Windows-Wifi-Client-Realtek-Rtl8192se-FOD-Package-amd64.cab` | 520985 | 1,312 | `5C274E427C7910797A601606ACFDFC258ADB6959` |
| 79 | Windows | `Microsoft-Windows-DirectoryServices-ADAM-Client-FOD-Package-wow64.cab` | 514110 | 2,182 | `2F077FA89736E0A19C3EE60FDDD43F482BB76B04` |
| 80 | Windows | `Microsoft-Windows-Printing-PMCPPC-FoD-Package-amd64.cab` | 391864 | 0,866 | `C3E566EDE4A031A1F2D69611D0FBD3F4230DE057` |
| 81 | Windows | `Microsoft-Windows-WMIC-FoD-Package-amd64.cab` | 319201 | 0,679 | `36313B456B3BBEF6E0C7B58FF26565620D87BD9C` |
| 82 | Windows | `Microsoft-Windows-WMIC-FoD-Package-wow64.cab` | 313895 | 0,664 | `C069006AF9DBA6CB88CE45C2C8618F5B8489607A` |
| 83 | Windows | `Microsoft-Windows-InternetExplorer-Optional-Package-amd64.cab` | 304859 | 1,167 | `A0B643553C867AEA48678FCFB50E7D2D43660F8B` |
| 84 | Windows | `Microsoft-Windows-VBSCRIPT-FoD-Package-amd64.cab` | 297810 | 1,109 | `8698F75CB848791758647AB8F4714B31FA01AFF5` |
| 85 | Windows | `Microsoft-Windows-Ethernet-Client-Intel-E1i68x64-FOD-Package-amd64.cab` | 286896 | 0,976 | `3FE09E171F3007D600F14864E8D1FAF66867C6BF` |
| 86 | Windows | `Microsoft-Windows-VBSCRIPT-FoD-Package-wow64.cab` | 258215 | 1,022 | `2999B427B9511863DB434FF5B0D04C2D2D902E2D` |
| 87 | Apps | `LightboxApp_24.24010.29003.0_scale-150.msix` | 255609 | 0,943 | `B9465565B969D0357E7D7E1B9C12C22C8E699888` |
| 88 | Windows | `Microsoft-Windows-Ethernet-Client-Realtek-Rtcx21x64-FOD-Package-amd64.cab` | 249627 | 1,293 | `2A0F1820A71FD47304A6E1BF56B7E88289CB0D08` |
| 89 | Apps | `Microsoft.NET.Native.Runtime.x64.2.2.appx` | 244530 | 1,161 | `E1A85885FD4453165061351651289CCE8F8590C4` |
| 90 | Windows | `Microsoft-Windows-TerminalServices-AppServer-Client-FOD-Package-wow64.cab` | 241087 | 1,198 | `F40CC5BB542C98DE262259391E86414CE46101F4` |
| 91 | Windows | `Microsoft-Windows-Ethernet-Client-Intel-E2f68-FOD-Package-amd64.cab` | 238315 | 1,308 | `892D7311CA63B60A398874B1FB7422F815C503E7` |
| 92 | Windows | `Microsoft-Windows-Notepad-System-FoD-Package-amd64.cab` | 210935 | 0,530 | `F4F1632BC6ABD2969422B8BBE98883EF2FA3F498` |
| 93 | Windows | `Microsoft-Windows-StepsRecorder-Package-amd64.cab` | 207693 | 1,280 | `22F91760C3FA42F382292CD51AFFB76ECABEE90D` |
| 94 | Apps | `LightboxApp_24.24010.29003.0_scale-125.msix` | 201363 | 0,906 | `D576C1B22150B1B27A95F40617D2A20AEB2DFF6C` |
| 95 | Windows | `Microsoft-Windows-Notepad-System-FoD-Package-wow64.cab` | 196890 | 6,657 | `EA7D68DA32F61A0A16C23E2EB4B65802FBBAC235` |
| 96 | Apps | `Calculator_11.2311.0.0_scale-400.msix` | 177363 | 0,830 | `3F9F5B62D159F2BAA6499CB39A681F40C3B3C174` |
| 97 | Windows | `Microsoft-Windows-ProjFS-OptionalFeature-FOD-Package-amd64.cab` | 173810 | 0,469 | `6FBD57EFA615F0E096B8923B84C1FC5B59474322` |
| 98 | Windows | `Microsoft-Windows-LanguageFeatures-OCR-en-us-Package-amd64.cab` | 158380 | 0,615 | `163F54FB4BEA9228A06373369A83D92A6A0EA60B` |
| 99 | Apps | `LightboxApp_24.24010.29003.0_scale-100.msix` | 133669 | 2,996 | `EDE3972B0CF189BDF5DE3440E1395EE1FC18CC5F` |
| 100 | Windows | `Microsoft-Windows-StepsRecorder-Package-wow64.cab` | 131254 | 0,451 | `76BAEAF210169A209845823A3947FACBC7B66AED` |
| 101 | Windows | `Microsoft-Windows-WinOcr-FOD-Package-amd64.cab` | 121856 | 0,376 | `4FF99AACA0ACC878638BA5AA046AB5B506F61EEF` |
| 102 | Windows | `Microsoft-Windows-PowerShell-ISE-FOD-Package-wow64.cab` | 114691 | 0,448 | `9FAD57A164DE7C312448538C95BB71702EBC3A53` |
| 103 | Windows | `Microsoft-Windows-WinOcr-FOD-Package-wow64.cab` | 108025 | 0,327 | `36320EE8317824A3510A86E6A5C8A65DA289EC48` |
| 104 | Windows | `Microsoft-Windows-SmbDirect-FOD-Package-amd64.cab` | 103536 | 0,367 | `DC12CB24F855A789ABF6D670CBEA8C12D9475E3F` |
| 105 | Apps | `NotepadApp_11.2312.18.0_scale-400.msix` | 100727 | 1,348 | `E1B3C90A746FB31FBCFF65E2BC00DF0C3084BDC3` |
| 106 | Apps | `AppInstaller_scale-400.msix` | 96764 | 0,753 | `2BBB719E68D556C1087A527C179F6628B5148C6D` |
| 107 | Windows | `Microsoft-Windows-Telnet-Client-FOD-Package-amd64.cab` | 90721 | 0,457 | `AA2E3F84F5ED166340FFB7321CB47FE16B647280` |
| 108 | Windows | `Microsoft-Windows-Ethernet-Client-Vmware-Vmxnet3-FOD-Package-amd64.cab` | 69609 | 0,744 | `AD5803FF3227B08A8E9D9DE8CE041D3EE832BB37` |
| 109 | Windows | `Microsoft-Windows-EditionSpecific-Professional-WOW64-Package.ESD` | 62934 | 0,802 | `73889B13C0B68E3D67CF7931739265DAE9BAE0F8` |
| 110 | Apps | `Calculator_11.2311.0.0_scale-150.msix` | 61491 | 0,681 | `35A9FB133E2A4C551F6F45C83E1581CDDC77AF2D` |
| 111 | Apps | `Calculator_11.2311.0.0_scale-125.msix` | 53789 | 0,539 | `28B1EF02977074765CE3B5BB5DB16B7309E5B617` |
| 112 | Windows | `Microsoft-Windows-EnterpriseClientSync-Host-FOD-Package-wow64.cab` | 48989 | 0,414 | `11FD8C564B1C30D56E3412BE690BE5F729438A3F` |
| 113 | Apps | `Calculator_11.2311.0.0_scale-100.msix` | 43853 | 0,631 | `8D5784B2961DDFE3821C298E31E4513F349D821A` |
| 114 | Apps | `NotepadApp_11.2312.18.0_scale-150.msix` | 40014 | 0,529 | `13165EB74177638A1F2F9EBCAE5DCC3C4CDC05B4` |
| 115 | Apps | `AppInstaller_scale-150.msix` | 39742 | 0,783 | `81D24D2CB11B0BFC9AC69EAA4C3793ACB002294D` |
| 116 | Windows | `Microsoft-Windows-TFTP-Client-FOD-Package-amd64.cab` | 37295 | 0,407 | `8C0B685063DCFC777F8F89282161BC58479A7F79` |
| 117 | Apps | `AppInstaller_scale-125.msix` | 35958 | 1,149 | `FE6D957CBA5C058D237434F91CA17EDCCBE2A474` |
| 118 | Apps | `NotepadApp_11.2312.18.0_scale-125.msix` | 35671 | 0,527 | `D14B387D0D11072E54AA6AA4973D133928ED1D91` |
| 119 | Windows | `Microsoft-Windows-SimpleTCP-FOD-Package-amd64.cab` | 35509 | 0,364 | `B5FA0022D95480EC56C05BE80BFCFAEB4DB38F37` |
| 120 | Apps | `AppInstaller_scale-100.msix` | 32717 | 9,002 | `17C09E7AA0906DA13EBB6BDBB28A20AD1044BB18` |
| 121 | Apps | `NotepadApp_11.2312.18.0_scale-100.msix` | 29928 | 2,216 | `077B3B6BC9ADA27A3E6813AF46DCE44FFEA74A08` |
| 122 | Windows | `Windows11.0-KB5121794-x64.cab` | 26004 | 0,354 | `EDC390E77424858ED95964E071638F4AEC308C76` |
| 123 | Windows | `Microsoft-Windows-Wallpaper-Content-Extended-FoD-Package-amd64.cab` | 24608 | 0,382 | `F2B8D5F6E26212A4F18A69FF5FDD7205288F3326` |
| 124 | Windows | `Microsoft-Windows-Not-Supported-On-LTSB-WOW64-Package.ESD` | 24302 | 0,535 | `E064C990D3D94E2562E4EFDDDDBDFDE0A8A074D3` |
| 125 | Windows | `Microsoft-Windows-Foundation-Package.ESD` | 24238 | 0,616 | `E691507FEAD50CF14CA7DDCAF7EEA0E440A3838E` |
| 126 | Apps | `Microsoft.DesktopAppInstaller_8wekyb3d8bbwe.msixbundle` | 9564 | 0,181 | `AC6BEC437BCEDB6420E8AA7F5D8296B9CE5ED44C` |
| 127 | Apps | `Microsoft.Windows.Photos_8wekyb3d8bbwe.msixbundle` | 9316 | 0,982 | `A3C43B8C724B17EF2E26D1962CFF89236607294A` |
| 128 | Apps | `Microsoft.WindowsNotepad_8wekyb3d8bbwe.msixbundle` | 9262 | 0,274 | `6EB585D6F139301F50DBD8A23A66A38EE88970B5` |
| 129 | Apps | `Microsoft.WindowsCalculator_8wekyb3d8bbwe.msixbundle` | 9049 | 0,339 | `C19861ED34DD9AFABDBE35314E41E0B35DE9B489` |
