# BlueLite v1.0 · R055 OP64 · 2026-12-28

RC6.4 · 26300.10253 Pro x64 en-US on PS7 x64. Journal `C:\work\logs\R055_20261121\OP64_20261228`. Hard limit `C:\work` 200000000000 B. Check peak growth before operations with `C:\work\scripts\R055_OP63_MeasureTemp_v1.ps1` and retire analyzed working copies after independent QA. Preserve ZIPs, originals, B604/Final64, B6175/Final75, B6253/Final53, OP14, R052 and VM dependencies. [OP63](development/UUP_WORKSPACE/R055/R055_OP63_Storage_Lab_20261228.md).

Final53 `C:\work\_UUP\temp\R055_OP62\Final53\BlueLite_PRE_MAX_26300.10253_Pro_x64_en-US_Transport.iso` 5185021952 B SHA256 `3910D8DAE4645421C1EE0B06E382B769E9C6D38A139254334F25A3B76EC4A1F7`. [One isolated OP63 trial approved](development/UUP_WORKSPACE/R055/R055_OP64_DESIGN_POST_20261228.md) on this ISO only, no activation or NIC. OP63 VM f13eb157-cc64-4367-bae1-42e723a7bb02 with 4 GiB fixed and two CPUs. Do not restart Build or use OP52/53 disks.

[16 matched Setup samples](development/UUP_WORKSPACE/R055/R055_OP64_TIMES_POST_20261228.md) · [CSV](https://github.com/johnny-belgrade/windows/raw/90c4518a6f275736b370b82db2ba2fa2eae52452/development/UUP_WORKSPACE/R055/R055_OP64_SetupTrials_10253.csv). UEFI language medians A 8431.5 / B 7530.5 ms. BIOS A 10826.5 / B 10530.5 ms with split pairs. Dual XPRESS lab B 5229430784 B [retired after tests](development/UUP_WORKSPACE/R055/R055_OP64_RETIRE_POST_20261228.md). A retains dual LZX.

Setup media comparison complete. OP63 was Off after OP63 diagnostics. Recheck live state before next input.

**ONE NEXT** · Start or reconcile the authorized Final53 trial in OP63 with classic Setup. Accept terms once in that guest and measure first desktop, disk usage and repeat boots.

[BlueLite_PRE_MAX_26300x_R055_OP60_RC6_4.zip](https://github.com/johnny-belgrade/windows/raw/f11026b2882328c2089616f592f4eec7e12ccf23/development/UUP_WORKSPACE/R055/BlueLite_PRE_MAX_26300x_R055_OP60_RC6_4.zip) · SHA256 `BA0912079F51AE50D9B3004887D72E42033B3545EAE169651FC69AF3620B81BF` · 224320 B · [verified one ZIP only](development/UUP_WORKSPACE/R055/R055_OP60_DELIVER64_POST_20261226.md) at `C:\work\_UUP\R055_PREMAX_26300x_OP60_RC6_4`.

**Installation requirement.** After language and keyboard select **Previous Version of Setup** on the setup option page. Stop if unavailable. On .10248 the modern installer requested the omitted winre.wim before OS apply and failed with [0x80070003](development/UUP_WORKSPACE/R055/R055_OP53_RC4_PANTHER_POST_20261215.md). Original media unchanged.
