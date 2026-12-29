# OScam-Supercam-IPK

Automated GitHub Actions CI/CD that clones the latest release tag of
[`oscam-indexed/oscam-index`](https://gitlab.com/oscam-indexed/oscam-index),
cross-compiles **OSCam + SuperCam (AIO + CWC + SmartFilter + StreamRelay + all card readers)**
on **Ubuntu 18.04 (GCC 7.5, `GLIBC_2.17` max)** with static `libusb-1.0`, `libpcsclite` and
`libdvbcsa`, packages a **single universal Enigma2 IPK (`Architecture: all`)** following the
multi-image installer layout from Levi45 (`MOHAMED_OS` / `Levi45`), verifies conformance, and
publishes the release on GitHub.

## Supported Receivers (1 Universal IPK)

Because every binary uses built-in crypto (`SSL support: no`) and statically linked
`libusb-1.0`, `libpcsclite`, and `libdvbcsa`, there is **no OpenSSL version mismatch** across
Enigma2 images (`ssl102`, `ssl111`, `ssl310`, `ssl400`).

| Binary inside IPK | Flags | Target Receivers |
| --- | --- | --- |
| `oscam-mips` | `-march=mips32 -mno-synci` + pure MIPS32r1 `__bswapsi2` stub | **Broadcom BMIPS5000 V1.1** (`mips1`/`mips2`/`mips32r1` only — **0 MIPS32r2/r6 instructions** verified in CI) + backward-compatible with all `mips32r2` receivers (Vu+, Dreambox, Zgemma, DM800 clone `7401c0`) |
| `oscam-arm` | `-mcpu=cortex-a7 -mfpu=neon-vfpv4 -mfloat-abi=hard` | **GigaBlue UHD IP 4K** (`Hi3798MV200`), Vu+ 4K, Zgemma, Octagon SF8008, Dreambox DM900/DM920 |
| `oscam-aarch64` | `-mcpu=cortex-a73.cortex-a53` | Dreambox ONE / TWO 4K and ARM64 Enigma2 receivers |

Covers 30+ Enigma2 image layouts (OpenATV, OpenPLi, VTi, BlackHole, OpenBlackHole, OpenSPA,
EGAMI, Pure2, OpenViX, OpenHDF, OpenNFR, OpenDroid, SatdreamGr, TeamBlue, OpenEight, OpenMips,
OpenPlus, Merlin3/4, Dream-Elite OE2.0/2.5/2.6, GP3/GP4, OoZooN, Newnigma2, Demonisat, PeterPan,
PowerSat, Domica, SatLodge, HDsatelit, Levi45 Manager, TV/NSS Manager).

## Default Configuration Highlights (`/etc/tuxbox/config/`)

Existing user configuration files are **never overwritten** on upgrade. Fresh installs receive:
- Optimal general Enigma2 performance (`lb_mode = 4` SmartCW Clean First, `preferlocalcards = 1`, `waitforcards = 1`, `disablecrccws = 1` with multi-CAID exemption list, `secfilter_enable = 1`).
- **All CAIDs accepted** (no restrictive CAID filtering).
- **SmartFilter + SuperCam P2P coherent** (`auto_tune_resources = 1`, `auto_connect_max = 30`, `softcam_share = 1`, `CHANGE_ME` placeholders, `[supercam]` disabled by default until configured).
- **TS Judge ready out of the box** (`smartcw_tsv_enable = 2`, `smartcw_tsv_mode = 0`, `smartcw_tsv_dmxcsa_caids = *`, `smartcw_tsv_upstream = 1`): open **WebIf → Config → Smart Filters** and click **Install dmxcsa** (mode 2) or **Install dmxcsa 2.0cs** (mode 3) for kernel TS Judge + `TSV_FB` + SuperCam P2P SID quarantine.
- **Simultaneous DVBAPI `1814` & `0100`** (`request_mode = 1`, `dual_1814_0100 = 1`, `server_bridge_1814_0100 = 1`, and `B: 1814 -> 0100` rules in `oscam.dvbapi`).
- **Internal smartcard readers** (`/dev/sci0`, `/dev/sci1`), Smargo, PCSC, `constcw`, and remote `cs378x`/`newcamd`/`cccam` templates — all shipped disabled (`enable = 0`) with `CHANGE_ME` placeholders and zero hardcoded keys.
- Automatic `pmt_mode` detection at install (`0` on Dreambox/DreamOS, `6` on SF8008/Octagon/Vu+/GigaBlue/others).

## CI/CD Schedule & Triggers

Workflow: `.github/workflows/build-release-ipk.yml`
- **Nightly**: `cron: '0 0 * * *'` (every day at 00:00 UTC) — skips rebuild if the latest GitLab release tag already has a matching GitHub Release.
- **Manual**: `workflow_dispatch` with optional `ref` (tag/branch override) and `force_rebuild` toggle.
- **Validation**: runs on pushes/PRs touching scripts, templates, configs, or workflow.
