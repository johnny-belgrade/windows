# R055 OP05 POST — independent reference omission comparison PASS (2026-12-08)

**Source audit PASS; HyperV REQUIRED_INDEX3; FoDMetadata RESOURCE_CLOSURE_PASS / DOWNLOAD_DEPENDENCY_HOLD; SAFE_SKIP_DOWNLOAD 0.** No download, image change, ISO, VM, or boot measurement.

Original Professional amd64 en-US 26300.10066 UUID 0344497f-5f08-49b5-9eae-6adf91923a2e, OP04 Current blob 1189f80bae20d2860fb34a0a9e635d09d98d80f5. OP05 PRE blob 4b8db914f332d2fc8a7f8e2673bb890bb0e9872b readback exact. PS7 7.6.9 rehashed OP04 graph and QA exact; native producer PID1568 EXIT0 63.17s and separate QA02 PID1592 EXIT0 27.44s, both fresh. QA01 PID6448 failed before provider comparison because ConvertFrom-Json parsed UTC as DateTime, not a source mismatch; PID5712 confirmed exact timestamp and bytes; correction plan journal blob 4adb196f61bf64a129195a63714da49f980946f0. QA02 used DateKind String and independently recreated three explicit reference unions and set differences; all 89 provider data-hash counts/digests and file size/time matched. Existing receipts untouched.

| Native source metadata ESD index | Distinct nonzero data SHA1 | Missing full set | Additional missing without HyperV | Additional missing without FoDMetadata |
|---|---:|---:|---:|---:|
| 1 Setup media | 934 | 0 | 0 | 0 |
| 2 temporary WinRE | 11754 | 0 | 0 | 0 |
| 3 Professional | 50152 | 0 | 6 | 0 |

89 provider ESDs (19 original, 70 CAB-derived); union 56067 data hashes. This is resource-table/stream closure, not a full content verification of every ESD blob or an actual converter run. Converter uses own source for index1 apply and index2 export without globbed references, and globbed original/temp references for index3; full union comparison on 1/2 is an additional diagnostic, not certification of either stage. Native code SHA256 32878E09B87C87FE25CC31AAAEA12D29A0FF18582A54EE69EBCDB0F2D6B36163: lines 711 Setup media apply, 749–760 WinRE-to-boot, 988–1024 index3 export, 1061–1089 temporary WinRE/export/updates and installed WinRE branch, 1135–1199 Setup boot rebuild, 1294–1306 Setup and index3 metadata extraction, 1505–1551 CAB scan/update.mum/capture, 1955–1970 reference cleanup/reorganization. Producer records actual line text and independent QA matched it; no exhaustive proof of opaque downstream CBS/LCU/Setup metadata consumers.

HyperV source CAB 28647459 B SHA256 0B68C5E61CE1655FC7D6594D02B664BC83BDAD249D4F725FF24899B3DADFF749; derived ESD SHA E872518943E381E9BFE9D72A31B48AA99E101199789652841087DD178094D931. Six unique index3 resources in Windows\servicing\Packages independently matched to target ESD members:

- HyperV-Feature-VirtualMachinePlatform-Client-Package~31bf3856ad364e35~amd64~~10.0.26100.1.cat — 3110C2A21CD2C6ADC8EAB1026A074683FA6147A9
- same identity .mum — 798DCA405708EE92CE116FDDD7A862ECF92AE2D0
- HyperV-OptionalFeature-VirtualMachinePlatform-Client-Disabled-FOD-Package~31bf3856ad364e35~amd64~~10.0.26100.1.cat — F34F1895D85FAC8B6496A6A23CEDA1DC575A71E8 (ESD update.cat)
- same identity .mum — 2A7E21AB30A8B4A42334294016E9D4B6F18CEC86 (ESD update.mum)
- Microsoft-Windows-HyperV-OptionalFeature-VirtualMachinePlatform-Client-Package~31bf3856ad364e35~amd64~~10.0.26100.1.cat — 15DEC7D2756E84C0333FBE1641B5F9E1385532C3
- same identity .mum — D2F963B78EB41BB898983E3D6665538FB99ABBF7

This explains OP04's missed witness: generic update.cat/update.mum rename and alternate servicing CAT/MUM identities not covered by its narrower path mapping. Exact current ESD reference set cannot omit this source. No claim that every original CAB member was separately extracted/rehashed; original CAB and derived ESD whole-file SHA independently verified. Preserve HyperV HOST floor.

FoDMetadata CAB 575962 B SHA256 2FFB76559C0E77037DBD39748C89659CFA24DEBA2E5A0B562FA1280696BDE22E; derived ESD SHA 7E31AFCD6A1DA3512404BDE86BD7AC276E5A07BD83B41E3B7988F1F10469E7A9. Four metadata payloads (DesktopTargetCompDB_Conditions.xml.cab, DesktopTargetCompDB_FOD_Neutral.xml.cab, DesktopTargetCompDB_Neutral.xml.cab and FoDMetadata_Client.cab), update.cat and update.mum have alternative resource providers. Three nonzero ESD resources without alternative provider ($filehashes$.dat, the FoDMetadata component manifest and deployment manifest) are not required by the enumerated three source metadata index data stream sets. Zero hash directory entry is not a data resource. OP04 exact Professional CompDB direct edge remains, and actual downstream servicing/update/FoD-provider dependencies not proven redundant. Keep source CAB and installed FoDMetadata protected. No SAFE_SKIP_DOWNLOAD; potential transport-only 575962 B is not a measured saving. OP04 68 exclusive CABs + OP05 HyperV = 69 proven required staging of 70; one remaining download dependency HOLD.

Local immutable evidence directory C:\work\logs\R055_20261121\OP05_20261208: R055_OP05_NativeReferenceAudit.json SHA256 278077B4930EFC8A5222A81892CF4E867711216DD434E3CB8A576F16AD29C2BA; R055_OP05_IndependentReferenceQA.json SHA256 0897B40D9AF93A457896DF858B84B3BC7393A6F9E272EAC4864CDCE45E02EDBA. Native QA independently rehashed protected install.wim 5588286200 B SHA 4BB7038FBC5365A6775CD1023A4694F7EE5D55A48F8EECFC3EF28439C8B0052D and Setup boot.wim SHA 465AA39E91C94009225A79FD582976D9FDB654EEC75D314C100ADFB6984CEA8A; DISM0, VM3Off. SIZE_HOLD +88286200 B, no new ZIP/ISO/boot. Original queue unchanged, actual saved bytes 0.

**ONE NEXT:** close remaining FoDMetadata acquisition dependency by exact CompDB/CBS/LCU/Setup metadata provenance/consumer audit using existing evidence; if no full proof retain it (575962 B only) and classify KEEP_SKIP rather than repeatedly test; then separately scope remaining installed-image FoD/contributor size research. No new download/image/VM in this NEXT. Preserve all originals.
