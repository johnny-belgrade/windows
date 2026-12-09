# R055 MAINT04 TERMINAL — workspace storage reclamation PASS (2026-12-09)

Owner-directed administrative maintenance; NOT a work checkpoint. Current OP14 remains blob `6404d01abcade2163df8d01dca8b2f1212f408eb`. The inventory/cleanup requested by owner has been executed; do not repeat it based solely on historical Current wording.

## Verified outcome
| Measurement | Before | After |
|---|---:|---:|
| C:\work regular-file logical bytes | 186261043787 | 24140174903 |
| Files >50000000 B | 204 | 24 |
| Logical bytes of files >50000000 B | 177335374416 | 15267982849 |
| C: free bytes | 95012302848 | 257125523456 |
| VMs | 3 | 0 |

Net measured C: free increase 162113220608 B; 182 literal-path files removed (178 historical artifacts and four VHDX, including two under threshold per VM instruction). Total deleted logical 162109334607 B. Fresh inventory before final small receipt/doc writes; logical file size is not unique allocated NTFS size. Seven reparse aliases excluded, no target traversal. HOLD 0.

## Presence authority / retained dependencies
- All three historical Hyper-V VM registrations and all four inventoried VHDX absent. No checkpoints, no mounted images, no new VM, no host feature changes. Recreate VM when needed; prior DVD attachments and VM state in old records are historical only. Configuration evidence `C:\work\logs\R055_20261121\MAINT01_20261209\VM-Recreation-Compact.json`, SHA256 A7027F72992CF7266E9BA07A29572417A0D45F5B33C2C14D3FA933D2C512F24F.
- Active OP14 26300.10248 stage: all 129 payloads, 9066284266 B, fresh independent SHA1/size PASS. 19 of these exceed 50 MB (8649691092 B). Exact stage `C:\work\_UUP\temp\R055_OP14_10248_20261209\BlueLite_Work\OP45_SourceOnly_26300_10248_ece31378_f688c13b\BlueLite_Work\BlueLite_Stage_v11_3_26300_10248_ece31378_d44b29c9`. Original .10248 ZIP/triad and OP10_v2 candidate SHA256 unchanged. Do not redownload verified payload.
- Five temporary references (6618291757 B): `C:\work\_UUP\temp\R055_Photos_20261121\install.R055.Photos.LZX.wim` 5588286200 B (OneDrive/CBS provenance and comparison); `C:\work\_UUP\temp\R052\BlueLite_Work\OP45_SourceOnly_26300_10066_0344497f_0fce93d5\BlueLite_Work\BlueLite_Stage_v11_3_26300_10066_0344497f_24422d89\ISOFOLDER\sources\boot.wim` 821601077 B (matched Setup timing baseline); `C:\work\_UUP\R043_PREMAX_P1_20261112\OwnedEvidence\CBS_Hives_Snapshot\SOFTWARE` 76808192 B, `C:\work\_UUP\R043_PREMAX_P1_20261112\OwnedEvidence\CBS_Hives_Snapshot\COMPONENTS` 54788096 B, and `C:\work\E2E\BlueLite_Stage1_S30_26300.9711_CBSOwnerAudit\SOFTWARE.audit` 76808192 B (unique raw CBS ownership evidence). All reference SHA256 PASS. Reassess when the corresponding analyses finish; not permanent protection.
- Historical analyzed binary files in R035/R042/R045/R052/R054/R055 and older E2E/source/Golden paths were retired according to exact ledger. Old full historical UUP sets, WIM/ISO outputs and VHDX are NOT to be presumed available; metadata, scripts, evidence and other small archives were retained. The historical R052 stage is not a full source set; its specific boot.wim remains. Use exact per-path deletion ledger, not folder-name assumptions.
- No conversion, build, ISO, VM or Master change. Next actual work: resume verified OP14 source, plan build under corrected ISO target ~5.5 decimal GB; resolve Photos policy divergence and legacy cache constraints before conversion. Do not treat former maintenance step as still pending or promote maintenance to working checkpoint.

## Per-operation audit
- [MAINT01 PRE](R055_MAINT01_PRE_20261209_Inventory.md), [MAINT01 POST](R055_MAINT01_POST_20261209_Inventory.md) blob 1f996ee0b4751ad9fed19ef2f3bb229da0318219.
- [MAINT02 PREDELETE](R055_MAINT02_PREDELETE_20261209_VMs.md), [MAINT02 POSTDELETE](R055_MAINT02_POSTDELETE_20261209_VMs.md) blob d84fde60a115beaf6f71fe55203cb11018be877c.
- [All 204 dispositions](R055_MAINT03_20261209_ExactDisposition204.json) blob 5f91fa29a7efdea14ffe64e1533ad636982dd8e0; [MAINT03 PREDELETE](R055_MAINT03_PREDELETE_20261209_HistoricalLargeFiles.md), [MAINT03 POSTDELETE](R055_MAINT03_POSTDELETE_20261209_HistoricalLargeFiles.md) blob 00249790d1314ff9db3efb03d7158f6e536d6c90.
- [Actual 178-file deletion ledger](R055_MAINT03_20261209_ActualDeletionLedger.json) blob bcdef416de7e81ab896bd3eee0129cbf913d7a30; [Final independent QA including all 24 survivors](R055_MAINT04_20261209_FinalIndependentQA.json) blob e85a90261535e22512868c0a23b1db40da7416b0. Local `C:\work\logs\R055_20261121\MAINT01_20261209\Final-IndependentQA.json` SHA256 B7D47F0C1CB5462EFB0E47EC1C21B7360E6541AB11C40BBDFCB2FA8B4081D873, PID1464 EXIT0.

Owner decides any subsequent deletion after the remaining dependencies expire. No intervention required for this maintenance.
