# BlueLite v1.0 — R055 OP50 · 2026-12-11

Delivered **BlueLite_PRE_MAX_26300x_R055_OP50_RC3.zip** for Windows 11 26300.x Professional x64 en-US. [Immutable ZIP](https://github.com/johnny-belgrade/windows/raw/81817a3c2b5e78ca18f11e72b3dc2c29e2cdc50f/development/UUP_WORKSPACE/R055/BlueLite_PRE_MAX_26300x_R055_OP50_RC3.zip) · 224909 bytes · SHA256 `D72D132C9A766F3C688AB9DFFFE8AD200418B9555107D69C509D1E208E710DFC`. Host handoff: `C:\work\_UUP\R055_PREMAX_26300x_OP50_RC3\BlueLite_PRE_MAX_26300x_R055_OP50_RC3.zip`. Master, golden source archives and RDC policy preserved.

**Verified scope.** Physical compact-media builds on two genuine previously serviced UUP revisions using the same unmodified ZIP. The packer discovers the revision from the image. On both media, installed WinRE is absent, boot.wim retains two Setup indices (bootable index 2), 968 input members are verified by size and eight boot/install-critical members by physical SHA256. Independent archive and source digest checks passed.

| Revision | Compact ISO (bytes) | Straight ISO (bytes) | Saved (bytes) | Compact SHA256 |
|---|---:|---:|---:|---|
| 26300.10248 | 6740025344 | 6758639616 | 18614272 | `29015F00338D4AAFB31635275CDAAC28A75DB2B8385DB83CD541170B70384BC4` |
| 26300.10066 | 6653081600 | 6671724544 | 18642944 | `6D505844A4C9BDB7853FA32CBEBD8E86C5715CDA4B106EC1A17719C2C9DBFAC1` |


**Actual final-media boots.** Both compact ISOs reached the populated Windows 11 Setup language screen via Hyper-V Secure Boot UEFI and legacy BIOS. Matching sample upper bounds (.10248 UEFI/BIOS 10.058/15.049 s, .10066 UEFI/BIOS 10.052/15.034 s) are Setup observations. Each final test ended with the isolated VM Off and DVD detached. Neither installed-first-boot performance nor the 5.5 GB media objective has been demonstrated.

Windows evidence and ISOs: `C:\work\_UUP\temp\R055_OP50\Compact10248` and `Compact10066`. The private reconstructed .10066 input was retired only after exact keeper verification. Reconstruct from OP08 .10066 + MAINT01 pinned CAB if needed.

Firmware tests and terminal records are under [OP50 evidence](development/UUP_WORKSPACE/R055/). Source plan validation at OP49 covered .10066, .10075 and .10248. Fresh raw UUP-to-ISO servicing in RC3, first installed desktop and footprint remain unqualified. Windows PowerShell 5.1 reported Restricted, and the actual four-root RDC configuration retains its servicing restrictions.

**ONE NEXT.** Qualify ordinary end-to-end --build from a genuine original *_convert.zip on an owner-local build environment whose standing policy permits the required servicing; independently measure full installed first boot and footprint. Use the compact media as the physical A/B reference.

Previous live checkpoint and retained history: [OP48 snapshot at publication of RC1](https://github.com/johnny-belgrade/windows/blob/c6b765a32d9ba8a1c391febc865bd2220d8fab43/BlueLite_Current_Status.md).
