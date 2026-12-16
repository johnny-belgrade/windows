# BlueLite v1.0 · R055 OP53 · 2026-12-16

[BlueLite_PRE_MAX_26300x_R055_OP53_RC5.zip](https://github.com/johnny-belgrade/windows/raw/592028c6e127a46d6b668a5289ea02633ac1f1da/development/UUP_WORKSPACE/R055/BlueLite_PRE_MAX_26300x_R055_OP53_RC5.zip) · 227046 B · SHA256 `6F9F14D994AB680130E294B99065468F5F6E98E041514C013D28394DFB41B2CB`

**Installation requirement.** After language and keyboard select **Previous Version of Setup** on the setup option page. Stop if unavailable. On .10248 the modern installer requested the omitted winre.wim before OS apply and failed with [0x80070003](development/UUP_WORKSPACE/R055/R055_OP53_RC4_PANTHER_POST_20261215.md). Original media unchanged. RC5 adds installation guidance and --verify-media to the RC4 engine. No automatic boot.wim edit, EULA acceptance or test account in the package.

**Matched installation tests** · Windows 11 Professional 26300.10248, no NIC, 2 vCPUs, 4 GiB, 72 GiB blank guest disk, Secure Boot and TPM, classic Setup, same private lab OOBE settings. Owner accepted both test licenses. Desktop and Start confirmed, ReAgentC disabled and installed WinRE file absent. One trial apiece.

| Media | ISO bytes | Disk Next to Explorer | Last OS boot to Explorer | fsutil used bytes | Reserved bytes |
|---|---:|---:|---:|---:|---:|
| [RC4](development/UUP_WORKSPACE/R055/R055_OP53_RC4B_INSTALL_POST_20261216.md) | 5226952704 | 216.083 s | 30.857 s | 16343089152 | 6895308800 |
| [RC3](development/UUP_WORKSPACE/R055/R055_OP53_RC3B_INSTALL_POST_20261216.md) | 6740025344 | 216.706 s | 33.014 s | 16329482240 | 6897299456 |

Explorer can start before OOBE clears. Samples about 81 s after launch are early volume usage, not settled OS-only allocation. No speed claim. Both measured guests Saved. Native `C:\work\_UUP\temp\R055_OP53\RC4B` and `RC3B` contain Desktop.json and DesktopQA.json.

**Release checks.** [ZIP-only delivery](development/UUP_WORKSPACE/R055/R055_OP53_RC5_HANDOFF_POST_20261216.md) `C:\work\_UUP\R055_PREMAX_26300x_OP53_RC5`. [Git readback](development/UUP_WORKSPACE/R055/R055_OP53_RC5_PUBLISH_POST_20261216.md). RC5 verified OP51 [26300.10066](development/UUP_WORKSPACE/R055/R055_OP53_RC5_VERIFY_10066_POST_20261216.md) (5170477056 B) and [26300.10248](development/UUP_WORKSPACE/R055/R055_OP53_RC5_VERIFY_10248_POST_20261216.md) and [rejected a bad digest](development/UUP_WORKSPACE/R055/R055_OP53_RC5_NEGATIVE_POST_20261216.md). Both original media reached BIOS and UEFI Setup. .10066 installation untested. [RC5 plan](development/UUP_WORKSPACE/R055/R055_OP53_RC5_PLAN_POST_20261216.md) PASS on .10248. QA archive `C:\work\_UUP\UUP-history\R055_OP53_RC5\RC5-QA.zip` SHA256 `885A5E05FA694AF66E1996004AC7F121BED72F1546931ED4A0D03501539BFD65`. Journal `C:\work\logs\R055_20261121\OP53_20261215` and [Git](development/UUP_WORKSPACE/R055/). All 35 prior OP53 pairs matched before this update. Master, Handoff, RDC 4 roots/33 blocks and host policy unchanged. No host servicing launched.

**ONE NEXT** · Qualify a fresh owner-local raw UUP Build in a separate short staging root under `C:\work\_UUP` using RC5 and genuine .10248 UUPdump ZIP SHA256 `D1DD29C8DF7DE82D6B5C2B94249E72ED32D8A222C77434212D414E1F4C99A46C` with its matching metadata. Keep the handoff folder ZIP-only. Windows PowerShell 5.1 reported Restricted. Use an ordinary permitted local servicing environment. No RDC servicing retry. From that freshly staged package use elevated local CMD with the matching verified cache available:

```bat
PRE_MAX.cmd --build C:\work\_UUP\B52\SourceCache.json C:\work\_UUP\B52\OfficialApps.aria2
```

First verify there is no later run in progress. Only a new Build receipt qualifies its Stage for --transport-media. Do not treat either PlanBuild as conversion. A second raw revision, settled footprint, repeat first-boot tests and dependency qualification remain open. [OP52 snapshot](https://github.com/johnny-belgrade/windows/blob/8b4694775d1e834a4ee73a9e60cb98f6bd24d6d4/BlueLite_Current_Status.md).
