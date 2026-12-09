# R055 OP08 POST — owner ISO target correction, native budget and legacy gate audit PASS (2026-12-09)

**OWNER CORRECTION: approximately 5.5 decimal GB for the complete bootable ISO, NOT a 5.5 GB hard install.wim ceiling.** Prior R054/R055 SIZE_HOLD +88,286,200 B was an erroneous operational interpretation and is superseded, not a current acceptance gate. Owner reports previous install.wim <5 GB; exact artifact, build, compression, SHA and phase not yet verified. Do not invent it. Master §0T unchanged: final four-phase approximate 5 GB aspiration and installed footprint 14.5–15.5 GB remain distinct from the current owner-corrected ISO objective; no invented tolerance, no standalone hard WIM gate. Preserve historical records and protected Master/Handoff. No retroactive rewriting of proven native outcomes.

PRE e2b044ad2463be7505e28d4d659f9569d23a2b72, prior Current 812eab9b6f3e345f4acf83bb98a5403462c74f7d. Native PID1048 EXIT0, SHA256 A410BC2F84340F93516A6AEEE09C4063F6BC080924684985F2765DE6582F9C53. QA01 PID6180 EXIT1 at serialization ($matches collided with PowerShell automatic $Matches); zero-byte failed receipt preserved; corrective journal 4ab8a18f81530070a5ff627d2d02bb36869afda2. Fresh QA02 PID6364 EXIT0, SHA256 D19EA9C15BE71EC4D23091064198E791CFAD5D7C6E60C139312C544FDC31F286, independent file enumeration exact all 966 other member names and sizes, independent ZIP read and gate/source comparison, OP07 unique-hash arithmetic. Evidence C:\work\logs\R055_20261121\OP08_20261209\R055_OP08_NativeISOBudget.json and R055_OP08_IndependentISOBudgetQA_v2.json.

| Component | Bytes |
|---|---:|
| R055 OP02 install.wim (actual) | 5588286200 |
| Genuine .10066 Setup boot.wim (actual) | 821601077 |
| Remaining original ISOFOLDER 966 regular files (actual sum) | 270547345 |
| Projected raw media-file sum (not measured ISO) | 6680434622 |
| Nominal ISO target | 5500000000 |
| Projected raw payload gap | 1180434622 |
| Illustrative WIM budget with unchanged other files, before ISO overhead/dedup | 4407851578 |
| Remaining raw gap if all three OneDriveSetup blobs hypothetically saved | 982119648 |
| Remaining raw gap if all seven exploratory OP07 groups hypothetically saved | 923682762 |

Original Setup tree 968 files including original 7414889686 B install.wim (substituted in arithmetic only) and actual boot.wim. ISO overhead, duplicate extent optimization and final compressed transport choice not measured; raw file sum is neither actual ISO nor exact hard WIM ceiling. No actual bytes saved. OneDrive alone insufficient even at full hypothetical path-bound savings; do not remove protected paths to force size.

**Executable defect independently reproduced in protected R054 ZIP** SHA256 627B1696C832C69E7379269D1632D5D1A79D3BC6EB595C0FCFF4337100DD8423 (50 entries). Engine/BlueLite/BlueLite_PreDebloatWim.ps1 lines 18 default MaxInstallWimBytes=5500000000, 483 exact gate refusal, 484–495 conditional LZX:100 optimizer, 496–499 hard SIZE_HOLD / misleading owner gate PASS before export identity/atomic replacement. Actual converter patch caller Engine/BlueLite/BlueLite_PatchConverter.ps1 line117 invokes script; UUP.cmd line76 references it. Old ZIP unchanged and historical execution exit still true. DO NOT rerun R054 as corrected product. New version must remove hard WIM acceptance/refusal, retain integrity/identity/transaction gates, report WIM bytes, use real assembled ISO bytes and actual functional gates, distinguish nominal ISO engineering objective from final release and do not rename ESD to WIM. Evaluate supported LZMS/recovery ESD transport in separate verified derivative (not assumed compatible until Setup BIOS/UEFI and installation tests); retain serviceable LZX master. Corrected code/ZIP NOT_BUILT.

Pinned WIM SHA256 4BB7038FBC5365A6775CD1023A4694F7EE5D55A48F8EECFC3EF28439C8B0052D, Setup boot SHA256 465AA39E91C94009225A79FD582976D9FDB654EEC75D314C100ADFB6984CEA8A, DISM0, VMs3 Off. No new download, mutation, large disposable, ISO or VM. No new .9818 tests. Preserve protected floors. OP07 path-resource proof remains valid, its target inference superseded. Library 53 chat contains previous assistant misinterpretation, no exact historical sub5GB WIM found in targeted search; owner report preserved.

**ONE NEXT:** source-only corrected version of R054 PRE_MAX code in NEW folder/ZIP with removal of erroneous hard WIM gate, independent script AST/manifests/positive and negative gate QA and actual ISO-size reporting design; compare exact historical sub5GB evidence and evaluate separate serviceable WIM vs transport ESD/LZMS plan with source/provenance and Setup compatibility gates. No existing ZIP/image change. OneDrive exact component provenance remains priority contributor after correction; do not promise 5.5GB with it alone. Per-op protocol.
