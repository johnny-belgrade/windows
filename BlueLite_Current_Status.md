# BlueLite v1.0 — R055 OP52 · 2026-12-12

The released package is [PRE_MAX RC4](https://github.com/johnny-belgrade/windows/raw/6dfdad94d9fca7a03dd40ba35b28da9a6633f602/development/UUP_WORKSPACE/R055/BlueLite_PRE_MAX_26300x_R055_OP51_RC4.zip), SHA256 `34602A063C9714F25D4ECB4BBA906E18447AC090D6282AF4E5EF741F24FC75F8`. OP51 qualified final media on 26300.10066 and 26300.10248. OP52 prepared the next full .10248 run.

The verified owner-local source directory is `C:\work\_UUP\B52`. It contains the exact release and original UUPdump ZIP SHA256 `D1DD29C8DF7DE82D6B5C2B94249E72ED32D8A222C77434212D414E1F4C99A46C`. Cache planning requires this hierarchy because the cache helper confines its files and logs to `C:\work\_UUP\`. The first plan in `C:\work\BL52` returned exit 17 and remains diagnostic evidence. The corrected public plan exited 0, native run `R045_OP46_PlanBuild_20261212T0250047698350Z_91e8d094`; independent plan digest `40C1F29279FAF134DC0A9D95B2C821695AB4DEFDB0CC68CC11D4AA2039E8752E`. Verified Windows queue 98, original Apps catalog 2798, available cache 129/129. All 9,066,284,266 payload bytes and both converter tools were independently checked. [Payload verification](development/UUP_WORKSPACE/R055/R055_OP52_PAYLOAD_POST_20261212.md).

**ONE NEXT** — on an ordinary owner-local build environment permitting the required native servicing, run the following in an elevated local CMD with the verified inputs available at the given paths:

```bat
C:\work\_UUP\B52\PRE_MAX.cmd --build C:\work\_UUP\B52\SourceCache.json C:\work\_UUP\B52\OfficialApps.aria2
```

The connected host reports effective Windows PowerShell 5.1 policy `Restricted`. No fresh full build receipt was found. Verify the *new* Build-mode report under `B52\BlueLite_Logs` before following its Stage to the final transport packer. The PlanBuild stage is ineligible for that step.

For the existing RC4 media install test, Hyper-V guest `BlueLite-R055-OP52-RC4`, ID `b6eeab8f-a0ea-4597-8c4f-d226bc02ccaa`, is Saved at the Microsoft license screen. New 72 GiB dynamic disk, 4 GiB RAM, two vCPUs, Secure Boot, TPM and no NIC. Terms acceptance is pending the owner's decision. First installed desktop time and installed footprint remain unmeasured. [VM checkpoint](development/UUP_WORKSPACE/R055/R055_OP52_SAVE_VM_POST_20261212.md). Native evidence: `C:\work\logs\R055_20261121\OP52_20261212`.

### Previous measured release

# BlueLite v1.0 — R055 OP51 · 2026-12-11

[BlueLite_PRE_MAX_26300x_R055_OP51_RC4.zip](https://github.com/johnny-belgrade/windows/raw/6dfdad94d9fca7a03dd40ba35b28da9a6633f602/development/UUP_WORKSPACE/R055/BlueLite_PRE_MAX_26300x_R055_OP51_RC4.zip) · 226289 bytes · SHA256 `34602A063C9714F25D4ECB4BBA906E18447AC090D6282AF4E5EF741F24FC75F8`. Native handoff `C:\work\_UUP\R055_PREMAX_26300x_OP51_RC4`.

Both independently verified physical ISOs meet the original 5500000000-byte objective. The optional 7–8% increase was unnecessary.

| Revision | ISO bytes | Bytes saved vs OP50 compact ISO | Bytes below 5.5 GB | ISO SHA256 |
|---|---:|---:|---:|---|
| 26300.10248 | 5226952704 | 1513072640 | 273047296 | AC49C35D9AA65A0CC4887D2FFB10FC964B81372E5B444F472CCEEEB00C75FD2B |
| 26300.10066 | 5170477056 | 1482604544 | 329522944 | AB1EDC351784CFA0C5D9D961FC757A6BEE79ECDEE1C4EB9DD9B6CC203D9579F7 |

The same package reads the UUP revision from the installed index and builds UDF media for Windows 11 Professional x64 en-US. The .10248 public command reused the separately exported and verified matching ESD. The .10066 public command performed the default solid export. Each ESD matched the original install index tree and XML, passed wimlib integrity, and contained no installed winre.wim. The development WIM stays in the source. Each target had two boot.wim indices, boot index 2, working BIOS and Secure Boot UEFI entries. Independent physical extraction matched all 968 files per ISO (967 original file hashes and the verified install.esd).

Both final discs reached the Windows 11 Setup language UI in diskless offline VMs. Sampled upper bounds for .10248 (UEFI/BIOS) 12133/12119 ms; .10066 12112/12130 ms. All four tests ended Off with empty DVDs. ISOs and QA: `C:\work\_UUP\temp\R055_OP51\Transport10248` and `Transport10066`. OP51 PRE/POST records: [R055 evidence](development/UUP_WORKSPACE/R055/).


Native machine-readable evidence is in [R055_OP51_NativeEvidence_20261211.json](development/UUP_WORKSPACE/R055/R055_OP51_NativeEvidence_20261211.json). Disposable reconstructed Source10066 and the standalone .10248 ESD were retired after byte-level keeper checks. Both OP50 reference ISOs and both OP51 transport ISOs remain available.

**ONE NEXT.** Qualify the fresh raw UUP --build on an owner-local host whose ordinary servicing policy permits it, then install the resulting media on matched isolated VM disks to measure first installed desktop and on-disk footprint. OP51 qualified final packing of existing serviced UUP images. Scope is two actual 26300.x revisions, Pro x64 en-US. First installed boot, footprint and other revisions remain unmeasured.

[Previous OP50 checkpoint](https://github.com/johnny-belgrade/windows/blob/077bacf09d6b45a146c6e66225412765403b8127/BlueLite_Current_Status.md).
