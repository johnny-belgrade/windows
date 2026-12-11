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
