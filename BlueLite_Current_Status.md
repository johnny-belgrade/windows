# BlueLite v1.0 · R055 OP55 · 2026-12-17

[BlueLite_PRE_MAX_26300x_R055_OP53_RC5.zip](https://github.com/johnny-belgrade/windows/raw/592028c6e127a46d6b668a5289ea02633ac1f1da/development/UUP_WORKSPACE/R055/BlueLite_PRE_MAX_26300x_R055_OP53_RC5.zip) · 227046 B · SHA256 `6F9F14D994AB680130E294B99065468F5F6E98E041514C013D28394DFB41B2CB`

**Installation requirement.** After language and keyboard select **Previous Version of Setup** on the setup option page. Stop if unavailable. On .10248 the modern installer requested the omitted winre.wim before OS apply and failed with [0x80070003](development/UUP_WORKSPACE/R055/R055_OP53_RC4_PANTHER_POST_20261215.md). Original media unchanged. RC5 adds installation guidance and --verify-media to the RC4 engine. No automatic boot.wim edit, EULA acceptance or test account in the package.

**Local readiness HOLD · raw Build NOT_RUN.** [Resume verified](development/UUP_WORKSPACE/R055/R055_OP55_QA_POST_20261217.md) 99 unchanged files, no active job, 0 mounted images, no later build. [RC5 dispatch trace](development/UUP_WORKSPACE/R055/R055_OP55_TRACE_POST_20261217.md) confirms that BlueLite_UUP.cmd line 92 calls Windows PowerShell 5.1 for BlueLite_ResolveUUP.ps1 before the first cache seed at 137. PowerShell 7 PlanBuild exits earlier. [Preflight](development/UUP_WORKSPACE/R055/R055_OP55_CHECK_POST_20261217.md) returned 17 with effective Windows PowerShell Restricted, admin true, mounts 0, 129 payload lengths and 2 tools present. No Build invocation. No host policy, RDC scope, original, image or VM changes.

[R055_OP55_B54_RC5_Local_v1.ps1](https://github.com/johnny-belgrade/windows/blob/1750bbcd9954c935399f024a671a006833428f46/development/UUP_WORKSPACE/R055/R055_OP55_B54_RC5_Local_v1.ps1) · 6992 bytes · SHA256 `CBC0F849058000ED4D9028D2E759EC631455D2A30CE009E12FEBA8DF1B252A92`. [Installed locally](development/UUP_WORKSPACE/R055/R055_OP55_DELIVER_POST_20261217.md) for this B54 run only. [AST and source checks](development/UUP_WORKSPACE/R055/R055_OP55_SOURCE_QA_POST_20261217.md) passed. Build branch remains untested. Journal `C:\work\logs\R055_20261121\OP55_20261217`. Check-only receipt SHA256 `3C57DB789076F0349ED88D0E167972409F645ADE260DCFBD415E988446FDB31C`. [Local index](development/UUP_WORKSPACE/R055/R055_OP55_INDEX_POST_20261217.md) · [Sources](development/UUP_WORKSPACE/R055/R055_OP55_SOURCES_POST_20261217.md) · [Entry](development/UUP_WORKSPACE/R055/R055_OP55_ENTRY_POST_20261217.md).

**ONE NEXT** · Qualify RC5 raw 26300.10248 Build in a permitted owner-local environment. First reconcile any new LocalBuild.claim, Local_*.json and B54 logs. Keep B54, B52 and the OP14 cache in place. Close Explorer or Total Commander windows holding the servicing paths. From elevated local CMD only when normal Windows PowerShell execution permits the reviewed scripts, use once

```bat
pwsh.exe -NoProfile -File "C:\work\scripts\R055_OP55_B54_RC5_Local_v1.ps1" -Build
```

The local helper stops before launch on a failed check. Do not delete a claim or retry blindly. No RDC servicing. Preserve new `C:\work\_UUP\B54\BlueLite_Logs\PRE_MAX_Evidence_*.zip`, native files and local receipts even on HOLD. Require independent native Build, WIM and ISO proof before any transport step. Never use S7dbc6c41 from the plan.

[OP54 input and plan proofs](https://github.com/johnny-belgrade/windows/blob/fc876cd9ebc4612de567b63b6a40b89f755892f1/BlueLite_Current_Status.md) · 26300.10248 Professional amd64 en-US · 129/129 payload SHA1 checks, 9066284266 bytes · Plan SHA256 `B5537F2B46F69E9E1318A955B3775C2C6E64C1088DD0DEEF22AA22D7578F42CB`. Second raw revision, settled footprint, repeat boots and dependency checks remain open.

**Prior evidence** · [OP53 snapshot](https://github.com/johnny-belgrade/windows/blob/5dc6839681e7ebd599216d92d686f71756c23b02/BlueLite_Current_Status.md). RC4 and RC3 reached desktop with classic Setup on .10248 in one trial each. No speed claim or settled footprint. OP51 media measured 5170477056 bytes (.10066) and 5226952704 bytes (.10248). Both reached BIOS and UEFI Setup. No .10066 installed desktop proof. No new RC5 ISO.
