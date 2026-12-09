# R055 OP21 POST — original ISO, UEFI Secure Boot to responsive Windows 11 Setup

**PASS — single cold VM start, source-bound UEFI boot, visual timing baseline and pointer interaction.** Windows 11 Pro 26300.10248 x64 en-US, OP20 ISO `C:\work\_UUP\temp\R055_OP20\BlueLite_R055_OP20_26300.10248_Pro_x64_en-US.iso`, 6758639616 bytes, SHA256 43EA65218FF28CF7D110FE58BA6BF536CA82CCF00F432FFC5F6AB51DEC66F6F0 independently matched before and after OP21. Master fafe03d3309997c106c27c40281d5828e5a9bbb4 and OP20 Current at entry 578159fffabc4e55c86d9896371fd0b0661e7a93. The nominal full-ISO target of 5500000000 bytes is still exceeded by 1258639616 bytes.

**Configuration.** BlueLite-R055-OP21-UEFI GUID 5d33b7db-0c38-44d4-9a65-cc8a89f0f551 on DESKTOP-NHH4PMM, isolated Gen2 2 vCPUs, fixed 4096 MiB, no NIC/hard disk/checkpoints, MicrosoftWindows Secure Boot enabled, original ISO first DVD. Original optical boot prompt observed. Guest-only Space input was supplied during early sampling. No no-prompt ISO derivative, VHDX or OS installation. Host file cache was not controlled.

| Observed event | Time since Start-VM invocation | Evidence |
|---|---:|---|
| Stopwatch start | 0 | 17:01:29.9952145Z |
| Hyper-V worker VM started | 1.8731 s | 18500, Record 5 |
| Optical boot prompt | 1.894–2.134 s | Frame 0 |
| Hyper-V worker reported successful OS boot | 4.1856 s | 18601, Record 8, exact VM GUID |
| First visible WinPE purple desktop | 7.828–7.867 s | Frame 15 |
| First titled Setup window, loading | 8.932–8.963 s | Frame 18 |
| First populated language/time UI and enabled Next | 9.302–9.333 s | Frame 19, SHA 80119D141548A51E79002E24EC00FE5B0B6BDB842365C914E92C6C6F5605532C |

Upper observation time **7.460 s after host VM-start event**; 9.333 s from command invocation. These are first captured observations. Exact internal WinPE initialization time was not instrumented. Later mouse click visibly expanded time/currency choices, first changed image 17:04:58.0395682Z SHA 599F648E4AED9BBB566B6A2EE54356CFB0FF23ABC5107A16721B51636958346F. Native Enter/Tab returned success without visible GUI changes, keyboard interaction unconfirmed. Heartbeat NoContact during sampling, OS boot independently evidenced by video and worker event. No speed improvement, BIOS boot, installed first boot or footprint inferred from this one run.

**Evidence.** C:\work\logs\R055_20261121\OP21_20261209, original RGB565 samples and interaction frames under Frames. PID8548 capture EXIT0, 133/133 frames, 13 distinct timeline images. Boot.json F512B6E71AE385137DCD03BCADE1D54A3364B6076322763DA7733F7EA6208F2C; Timeline.ndjson 2E5A40DF0A4AFC65D14767E15DB68820CDBC8EC250886B9B4CA42CBE3E26811C; Pointer.json A1ECB034339A1EB0656E771E4C86DAA766302D2489443BD1E4489F42C4B5A690; independent QA PID8960 EXIT0, IndependentQA.json 99C082C00428CAFE9F3D72CE67E46CA323F30A239907656BEB1B2E6D49B94D7C. QA rehashed the physical ISO and frames, verified timeline ordering, time source, input receipt, both host events and final host state.

**Closeout.** Stop guard first blocked invalid expected path before mutation; pinned Config.json corrected it. PID1308 stopped guest and ejected ISO. The immediate Stop.json field was stale. New process PID8800 and fresh independent PID8960 confirmed VM Off, DVD path null, no HDD. One powered-off reusable VM retained with automatic start Nothing, no checkpoint. Host 0 running VMs, 0 WIM mounts, ISO detached, active project tools empty, C: free 215756288000 B at QA, no active RDC sessions. Ordinary host shutdown safe from BlueLite’s side.

**ONE NEXT OP22:** isolated Hyper-V Gen1 legacy BIOS baseline boot of the exact same ISO to responsive Setup. Pin media and use separate PRE, evidence and timing; leave OP21 configuration offline. Repeated comparable speed trials, installed footprint, keyboard path, size optimization and universal wrapper certification remain open.

Per-operation journal: [PRE](R055_OP21_PRE_20261209_UEFISetup.md) → [PREFLIGHT](R055_OP21_PREFLIGHT_20261209_UEFISetup.md) → [CONFIG](R055_OP21_CONFIG_20261209_UEFISetup.md) → [BOOT_PRE](R055_OP21_BOOT_PRE_20261209_UEFISetup.md) → [BOOT_LAUNCH](R055_OP21_BOOT_LAUNCH_20261209_UEFISetup.md) → [UI_PRE](R055_OP21_UI_PRE_20261209_UEFISetup.md) → [UI_OBS](R055_OP21_UI_OBS_20261209_UEFISetup.md) → [FOCUS](R055_OP21_FOCUS_20261209_UEFISetup.md) → [POINTER_PRE](R055_OP21_POINTER_PRE_20261209_UEFISetup.md) → [INTERACTIVE_PASS](R055_OP21_INTERACTIVE_PASS_20261209_UEFISetup.md) → [STOP_GUARD](R055_OP21_STOP_GUARD_20261209_UEFISetup.md) → [STOP](R055_OP21_STOP_20261209_UEFISetup.md).