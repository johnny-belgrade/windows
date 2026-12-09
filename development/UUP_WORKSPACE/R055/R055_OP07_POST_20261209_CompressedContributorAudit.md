# R055 OP07 POST — compressed resource contributor audit PASS (2026-12-09)

**PASS_PATH_RESOURCE_CLOSURE / PASS_INDEPENDENT_PATH_SET_BOUND. Actual image saving 0 B; SIZE_HOLD +88286200 B.** Prior Current 99ca151b885949284d7550fa8551e90526f4791e; PRE 337a7e4fa81f8f80598628ec60b90780fad40b90 exact readback. Genuine .10066 Pro amd64 en-US pinned physical R055 OP02 install.wim. Native PID6044 EXIT0 (57.50s); separately executed QA PID3848 regenerated all sets, exact group and union comparisons, receipt written, terminal session closed. Native SHA256 85CB001BD436BB9E7F3532054B93FC4A28B12FC6325238227634919924FF0301; independent QA SHA256 5607F56DAA6361B7ED6384D5C1FAA2516379E2F51D5E20E462CE987EF18BB3D5. Local C:\work\logs\R055_20261121\OP07_20261209\R055_OP07_NativeContributorAudit.json and R055_OP07_IndependentContributorQA.json. Native used path bitmask intersection; independent QA used per-group inside minus outside sets, and separately combined union. All 81298 data hashes mapped; unknown 0, unmapped 0, 158800 paths, 127630 nonzero stream references. WIM 5588286200 B = 5577212906 B unique stored data + 6994850 B metadata + 4078444 B other/overhead. Single index LZX non-solid. These are actual currently stored bytes, NOT native removal or recompression savings.

| Group | Touched stored B | Exclusive stored B | Shared outside B | Policy |
|---|---:|---:|---:|---|
| OneDrive | 199667282 | 199633290 | 33992 | Explore only, exact setup component priority |
| AI_Recall | 31256443 | 29736685 | 1519758 | Explore only; CoreAI/AIFabric/CBS shared runtime dependencies |
| Printing | 24115100 | 13595742 | 10519358 | Explore only; preserve print floor pending dependency audit |
| Calculator | 6609452 | 6411452 | 198000 | Existing protected AppX; no removal approved |
| Notepad | 4072627 | 4072627 | 0 | Existing protected AppX; no removal approved |
| Media | 6157980 | 2875638 | 3282342 | Explore only |
| Wallpaper_Theme | 29234609 | 426426 | 28808183 | Explore only; most bytes shared |
| Protected_Servicing | 191923082 | 187482916 | 4440166 | Protected |
| Protected_AppX | 100682415 | 99935990 | 746425 | Protected |
| Protected_Boot | 35730104 | 1939330 | 33790774 | Protected |
| OEM_Ethernet | 895959 | 868067 | 27892 | Protected |
| Non_enUS_locale_path | 7355638 | 628230 | 6727408 | HOLD broad path heuristic, not identity or language-removal proof |
| FoDMetadata | 1479550 | 572238 | 907312 | Protected OP06 |
| Protected_Driver | 104329883 | 0 | 104329883 | Protected |

Seven exploratory path groups combined exclusive union 256751860 B (deduplicated, not sum or approved removal budget); contains protected Calc/Notepad and broad OneDrive/AI/printing path classes, NOT a safe deletion set. Predicates are exploratory name matches, not ownership; complete hash coverage does not establish component dependency closure. Current R055 OP02 QA confirms Photos absent, all nine other AppX retained, 23 WiFi vendor caps absent, four Ethernet, language/Sense retained, no installed WinRE. Prior R054 after inventory (historical, not fresh R055 package enumeration) records Recall and MediaPlayback state0, Printing-PrintToPDFServices-Features and Printing-Foundation-Features state2; exact OneDrive name in CBS package list and provisioned AppX list absent. No claim OneDrive is independently removable CBS package. Preserve Calculator/Notepad and protected app/host floors. No new .9818 test.

**Priority finding:** 26 OneDrive-exclusive data hashes total 199633290 B, including just three distinct OneDriveSetup.exe hashes totaling 198314974 B:
- SHA1 054ff47240288181f2f472c9dc4a04c9c194d083, 85820100 B, both Windows\System32\OneDriveSetup.exe and WinSxS amd64_microsoft-windows-onedrive-setup_31bf3856ad364e35_10.0.26100.8521_none_c0f94796d61d5d64\OneDriveSetup.exe (same blob counted once).
- SHA1 4daf082212b19960852fe1ee0b30a8a65ab572d3, 56613816 B, WinSxS amd64_microsoft-windows-onedrive-setup_31bf3856ad364e35_10.0.26100.1_none_2233e98c8e9ce5f5\OneDriveSetup.exe.
- SHA1 9c979639e21277263fe04e3133f6baffcf5e5a7e, 55881058 B, WinSxS amd64_microsoft-windows-onedrive-setup_31bf3856ad364e35_10.0.26100.8521_none_c0f94796d61d5d64\r\OneDriveSetup.exe (rollback-path observation, not safe-to-delete classification).

These three blobs alone represent >2x remaining 88286200 B gap; current System32-linked blob alone is 2466100 B short. Other OneDrive matches include WindowsBackup/OOBE/Client.CBS assets and SettingsHandlers_OneDriveBackup.dll, not indiscriminate OneDrive removal targets. AI_Recall examples include DiscoveryOverlay.dll, AIFabric.Compatibility.dll in WindowsAppRuntime.CBS.2 and AIFabric.CBS.1.6; name match is not safe removal. No manual WinSxS deletion, no ResetBase or package visibility modifications authorized by this audit. No image modified, no new packages downloaded, no large disposable generated.

Protected install.wim SHA256 4BB7038FBC5365A6775CD1023A4694F7EE5D55A48F8EECFC3EF28439C8B0052D 5588286200 B and Setup boot SHA256 465AA39E91C94009225A79FD582976D9FDB654EEC75D314C100ADFB6984CEA8A independently matched. DISM0, VMs3 Off, RDC original 33 blocked commands and C:\work-only unchanged, no active terminal sessions. New R055 ZIP/ISO/boot NOT_RUN.

**ONE NEXT:** read-only exact OneDriveSetup component provenance and dependency audit of the three SHA1 resources: source UUP/CBS manifests/MUM and CU component ownership, all hardlink/stream references and current/old/rollback roles, native servicing options and existing .10066 health evidence. Identify a bounded supported post-stage removal/cleanup candidate with real compressed bytes and protected WindowsBackup/OOBE/CBS/servicing floors; if no supported route, explicitly HOLD and choose next eligible contributor. No direct WinSxS deletion or source/image mutation in this NEXT; any actual new-copy servicing/export requires distinct PRE and QA. Target 88286200 B actual physical gap. Follow individual PRE/readback/native/independent QA/POST/readback/Sources/Entry/local README prefix QA/Current CAS.
