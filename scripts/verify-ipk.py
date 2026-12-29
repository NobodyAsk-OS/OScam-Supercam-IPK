#!/usr/bin/env python3
"""Verify conformance of the universal OSCam + SuperCam Enigma2 IPK.

Checks:
  1. Valid ar archive with exact members: debian-binary, control.tar.gz, data.tar.gz
  2. debian-binary == b'2.0\\n'
  3. control metadata matches expected version and Architecture: all
  4. All shell scripts pass `sh -n` and have executable mode (0755)
  5. All 3 binaries (oscam-mips, oscam-arm, oscam-aarch64) exist, are 0755, valid ELF,
     and match the expected architecture & max GLIBC <= 2.17
  6. oscam-mips contains ZERO MIPS32r2/r6 instructions (safe for BMIPS5000 V1.1 mips32r1)
  7. Default configs have TSV Judge, SmartFilter, SuperCam, dual 1814+0100, and no leaked keys
  8. Companion .ipk.zip matches .ipk byte-for-byte
"""
import argparse
import io
import os
import re
import shutil
import subprocess
import tarfile
import tempfile
import zipfile

FORBIDDEN_MIPS_R2 = re.compile(
    r"^(ext|ins|wsbh|seb|seh|ror|rorv|rotr|rotrv|synci|rdhwr|di|ei|ehb|jr\.hb|jalr\.hb|mfhc1|mthc1|jalx|dext|dins)$"
)


def parse_ar(data: bytes):
    assert data[:8] == b"!<arch>\n", "Not a valid ar archive"
    off = 8
    out = {}
    while off < len(data):
        hdr = data[off:off + 60].decode("ascii")
        name = hdr[:16].strip().rstrip("/")
        sz = int(hdr[48:58].strip())
        out[name] = data[off + 60:off + 60 + sz]
        off += 60 + sz + (sz % 2)
    return out


def check_glibc_max(readelf_cmd: str, path: str, max_minor: int = 17):
    p = subprocess.run([readelf_cmd, "-V", path], stdout=subprocess.PIPE, stderr=subprocess.PIPE, universal_newlines=True, check=True)
    vers = sorted(set(re.findall(r"GLIBC_2\.(\d+)", p.stdout)), key=int)
    assert vers, f"No GLIBC symbols found in {path}"
    hi = int(vers[-1])
    assert hi <= max_minor, f"{path} requires GLIBC_2.{hi} (max allowed GLIBC_2.{max_minor})"
    print(f"  OK glibc max: GLIBC_2.{hi} ({os.path.basename(path)})")


def check_binary(arch_name: str, path: str, check_elf_tools: bool):
    file_out = subprocess.run(["file", path], stdout=subprocess.PIPE, stderr=subprocess.PIPE, universal_newlines=True, check=True).stdout.strip()
    print(f"  BIN {arch_name}: {file_out}")
    if arch_name == "oscam-mips":
        assert "MIPS" in file_out and "LSB" in file_out, f"Unexpected MIPS ELF: {file_out}"
    elif arch_name == "oscam-arm":
        assert "ARM" in file_out and "32-bit" in file_out, f"Unexpected ARM ELF: {file_out}"
    elif arch_name == "oscam-aarch64":
        assert "aarch64" in file_out or "ARM aarch64" in file_out, f"Unexpected AArch64 ELF: {file_out}"

    if not check_elf_tools:
        return

    if arch_name == "oscam-mips":
        re_cmd = shutil.which("mipsel-linux-gnu-readelf") or "readelf"
        od_cmd = shutil.which("mipsel-linux-gnu-objdump")
        check_glibc_max(re_cmd, path)
        if od_cmd:
            p = subprocess.run([od_cmd, "-d", path], stdout=subprocess.PIPE, stderr=subprocess.PIPE, universal_newlines=True, check=True)
            bad = {}
            for line in p.stdout.splitlines():
                parts = line.split("\t")
                if len(parts) >= 3:
                    op = parts[2].strip().split()[0]
                    if FORBIDDEN_MIPS_R2.match(op):
                        bad[op] = bad.get(op, 0) + 1
            assert not bad, f"MIPS32r2/r6 instructions found in {arch_name}: {bad}"
            print("  OK oscam-mips: 0 MIPS32r2/r6 instructions (pure MIPS32r1 verified)")
    elif arch_name == "oscam-arm":
        re_cmd = shutil.which("arm-linux-gnueabihf-readelf") or "readelf"
        check_glibc_max(re_cmd, path)
        attrs = subprocess.run([re_cmd, "-A", path], stdout=subprocess.PIPE, stderr=subprocess.PIPE, universal_newlines=True, check=True).stdout
        assert "VFPv4" in attrs and "VFP registers" in attrs, f"Expected hard-float VFPv4 ARM binary:\n{attrs}"
        print("  OK oscam-arm: Cortex-A7 / VFPv4 hard-float verified")
    elif arch_name == "oscam-aarch64":
        re_cmd = shutil.which("aarch64-linux-gnu-readelf") or "readelf"
        check_glibc_max(re_cmd, path)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--ipk", required=True)
    ap.add_argument("--version", required=True)
    ap.add_argument("--check-elf-tools", action="store_true",
                    help="Run cross-binutils GLIBC/ISA/MIPS32r1 opcode checks (used in CI)")
    args = ap.parse_args()

    ver = args.version.lstrip("v")
    ipk_bytes = open(args.ipk, "rb").read()
    zip_path = args.ipk + ".zip"
    assert os.path.isfile(zip_path), f"Missing zip archive: {zip_path}"

    print(f"=== Verifying {os.path.basename(args.ipk)} ({len(ipk_bytes)} bytes) ===")
    members = parse_ar(ipk_bytes)
    assert set(members.keys()) == {"debian-binary", "control.tar.gz", "data.tar.gz"}, f"Bad ar members: {members.keys()}"
    assert members["debian-binary"] == b"2.0\n", f"Bad debian-binary: {members['debian-binary']!r}"

    with zipfile.ZipFile(zip_path, "r") as zf:
        assert zf.testzip() is None, "Corrupt zip"
        assert zf.namelist() == [os.path.basename(args.ipk)]
        assert zf.read(os.path.basename(args.ipk)) == ipk_bytes
    print("  OK companion .ipk.zip verified")

    with tarfile.open(fileobj=io.BytesIO(members["control.tar.gz"]), mode="r:gz") as tc:
        names = {m.name: m for m in tc.getmembers()}
        assert "./control" in names, "Missing ./control"
        ctrl = tc.extractfile(names["./control"]).read().decode("utf-8")
        assert f"Version: {ver}" in ctrl, f"Version mismatch in control:\n{ctrl}"
        assert "Architecture: all" in ctrl, f"Expected Architecture: all:\n{ctrl}"
        for s in ("./preinst", "./postinst", "./postrm"):
            assert s in names, f"Missing {s}"
            m = names[s]
            assert (m.mode & 0o777) == 0o755, f"{s} mode {oct(m.mode)}"
            body = tc.extractfile(m).read()
            p = subprocess.run(["sh", "-n"], input=body, stdout=subprocess.PIPE, stderr=subprocess.PIPE)
            assert p.returncode == 0, f"{s} failed sh -n: {p.stderr.decode()}"
    print("  OK control metadata & lifecycle scripts (sh -n, 0755)")

    required_bins = {"oscam-mips", "oscam-arm", "oscam-aarch64"}
    seen_bins = set()
    cfg_texts = {}
    with tempfile.TemporaryDirectory() as tmp:
        with tarfile.open(fileobj=io.BytesIO(members["data.tar.gz"]), mode="r:gz") as td:
            for m in td.getmembers():
                if not m.isfile():
                    continue
                if m.name == "./tmp/SuperCam/installOSCam.sh":
                    assert (m.mode & 0o777) == 0o755
                    body = td.extractfile(m).read()
                    p = subprocess.run(["sh", "-n"], input=body, stdout=subprocess.PIPE, stderr=subprocess.PIPE)
                    assert p.returncode == 0, f"installOSCam.sh sh -n failed: {p.stderr.decode()}"
                    assert b"rm -R /tmp/*.ipk" not in body, "Destructive rm in installOSCam.sh!"
                    print("  OK installOSCam.sh (POSIX sh -n, 0755, non-destructive)")
                elif m.name.startswith("./tmp/SuperCam/OSCAM/"):
                    bname = os.path.basename(m.name)
                    assert (m.mode & 0o777) == 0o755, f"{bname} mode {oct(m.mode)}"
                    bp = os.path.join(tmp, bname)
                    open(bp, "wb").write(td.extractfile(m).read())
                    check_binary(bname, bp, args.check_elf_tools)
                    seen_bins.add(bname)
                elif m.name.startswith("./tmp/SuperCam/etc/tuxbox/config/"):
                    cfg_texts[os.path.basename(m.name)] = td.extractfile(m).read().decode("utf-8")
                elif m.name.endswith((".sh", ".emu")) or "/etc/init.d/softcam.OSCam_" in m.name:
                    body = td.extractfile(m).read()
                    p = subprocess.run(["sh", "-n"], input=body, stdout=subprocess.PIPE, stderr=subprocess.PIPE)
                    assert p.returncode == 0, f"{m.name} sh -n failed: {p.stderr.decode()}"

    assert seen_bins == required_bins, f"Missing binaries: {required_bins - seen_bins}"

    # Config sanity checks
    conf = cfg_texts["oscam.conf"]
    for needle in (
        "lb_mode                       = 4",
        "smartcw_enable                = 1",
        "smartcw_tsv_enable            = 2",
        "smartcw_tsv_dmxcsa_caids      = *",
        "smartcw_tsv_upstream          = 1",
        "request_mode                  = 1",
        "dual_1814_0100                = 1",
        "server_bridge_1814_0100       = 1",
        "auto_tune_resources           = 1",
        "auto_connect_max              = 30",
        "CHANGE_ME",
    ):
        assert needle in conf, f"Missing expected setting in oscam.conf: {needle}"
    dvbapi = cfg_texts["oscam.dvbapi"]
    assert "B: 1814" in dvbapi and "0100" in dvbapi, "Missing dual 1814+0100 B: rule in oscam.dvbapi"
    srv = cfg_texts["oscam.server"]
    assert "/dev/sci0" in srv and "protocol                      = internal" in srv
    for forbidden in ("rsakey                        = ", "boxkey                        = ", "mod50                         = ", "cwekey                        = "):
        for line in srv.splitlines():
            if not line.lstrip().startswith("#") and forbidden in line:
                raise AssertionError(f"Active hardcoded card key found in oscam.server: {line}")
    print("  OK default configs (all CAIDs, SmartFilter, TSV Judge, dual 1814+0100, internal readers, no leaked keys)")
    print("=== IPK VERIFICATION PASSED ===")


if __name__ == "__main__":
    main()
