#!/usr/bin/env python3
"""Build a deterministic universal Enigma2 IPK for OSCam + SuperCam.

Bundles built-in-crypto + static cardlib binaries for:
  - oscam-mips     (pure MIPS32r1, BMIPS5000 V1.1 compatible, GLIBC <= 2.17)
  - oscam-arm      (ARM Cortex-A7 HF / NEON-VFPv4, GigaBlue UHD IP 4K, Vu+ 4K, etc.)
  - oscam-aarch64  (AArch64 Cortex-A73/A53, Dreambox ONE/TWO 4K, etc.)
"""
import argparse
import hashlib
import io
import os
import tarfile
import time
import zipfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SOURCE_EPOCH = int(os.environ.get("SOURCE_DATE_EPOCH", int(time.time())))


def add_bytes(tf: tarfile.TarFile, name: str, data: bytes, mode: int = 0o644) -> None:
    info = tarfile.TarInfo(name=name)
    info.mode = mode
    info.uid = 0
    info.gid = 0
    info.uname = "root"
    info.gname = "root"
    info.mtime = SOURCE_EPOCH
    info.size = len(data)
    tf.addfile(info, io.BytesIO(data))


def add_dir(tf: tarfile.TarFile, name: str, mode: int = 0o755) -> None:
    info = tarfile.TarInfo(name=name)
    info.type = tarfile.DIRTYPE
    info.mode = mode
    info.uid = 0
    info.gid = 0
    info.uname = "root"
    info.gname = "root"
    info.mtime = SOURCE_EPOCH
    tf.addfile(info)


def build_ar(members) -> bytes:
    out = bytearray(b"!<arch>\n")
    for name, body in members:
        hdr = f"{name:<16}{SOURCE_EPOCH:<12}{'0':<6}{'0':<6}{'100644':<8}{len(body):<10}`\n".encode("ascii")
        assert len(hdr) == 60
        out += hdr
        out += body
        if len(body) % 2:
            out += b"\n"
    return bytes(out)


def build_control_tgz(version: str, sha: str) -> bytes:
    buf = io.BytesIO()
    with tarfile.open(fileobj=buf, mode="w:gz", format=tarfile.GNU_FORMAT) as tf:
        add_dir(tf, ".", 0o755)
        ctrl_in = open(os.path.join(ROOT, "template/control/control.in"), "r", encoding="utf-8").read()
        ctrl = ctrl_in.replace("__VERSION__", version).replace("__SHA__", sha)
        add_bytes(tf, "./control", ctrl.encode("utf-8"), 0o644)
        for script in ("preinst", "postinst", "postrm"):
            data = open(os.path.join(ROOT, f"template/control/{script}"), "rb").read()
            add_bytes(tf, f"./{script}", data, 0o755)
    return buf.getvalue()


def build_data_tgz(bins_dir: str, version: str) -> bytes:
    buf = io.BytesIO()
    seen_dirs = set()

    def ensure_dir(tf: tarfile.TarFile, path: str) -> None:
        parts = path.strip("/").split("/")
        cur = "."
        if cur not in seen_dirs:
            add_dir(tf, cur)
            seen_dirs.add(cur)
        for part in parts:
            if not part or part == ".":
                continue
            cur = f"{cur}/{part}"
            if cur not in seen_dirs:
                add_dir(tf, cur)
                seen_dirs.add(cur)

    with tarfile.open(fileobj=buf, mode="w:gz", format=tarfile.GNU_FORMAT) as tf:
        ensure_dir(tf, "./tmp/SuperCam/OSCAM")
        ensure_dir(tf, "./tmp/SuperCam/etc/tuxbox/config")

        # Installer script
        inst = open(os.path.join(ROOT, "scripts/installOSCam.sh"), "rb").read()
        add_bytes(tf, "./tmp/SuperCam/installOSCam.sh", inst, 0o755)

        # Binaries (all three architectures)
        for name in ("oscam-mips", "oscam-arm", "oscam-aarch64"):
            p = os.path.join(bins_dir, name)
            if not os.path.isfile(p) or os.path.getsize(p) < 100_000:
                raise RuntimeError(f"Missing or invalid binary: {p}")
            add_bytes(tf, f"./tmp/SuperCam/OSCAM/{name}", open(p, "rb").read(), 0o755)

        # Image camscripts / systemd units
        img_root = os.path.join(ROOT, "template/images")
        for r, ds, fs in os.walk(img_root):
            ds.sort()
            fs.sort()
            for fn in fs:
                if fn.startswith("."):
                    continue
                fp = os.path.join(r, fn)
                rel = os.path.relpath(fp, img_root)
                arc = f"./tmp/SuperCam/{rel}".replace(os.sep, "/")
                ensure_dir(tf, os.path.dirname(arc))
                data = open(fp, "rb").read()
                mode = 0o755 if (os.stat(fp).st_mode & 0o111) else 0o644
                add_bytes(tf, arc, data, mode)

        # Default tuned Enigma2 config files
        cfg_root = os.path.join(ROOT, "config")
        for fn in sorted(os.listdir(cfg_root)):
            if fn.startswith("."):
                continue
            fp = os.path.join(cfg_root, fn)
            if os.path.isfile(fp):
                add_bytes(tf, f"./tmp/SuperCam/etc/tuxbox/config/{fn}", open(fp, "rb").read(), 0o644)

    return buf.getvalue()


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--version", required=True, help="Release version without leading v (e.g. 1.5.6)")
    ap.add_argument("--sha", required=True, help="Short git commit SHA of oscam-index source")
    ap.add_argument("--bins-dir", required=True, help="Directory holding oscam-mips, oscam-arm, oscam-aarch64")
    ap.add_argument("--out-dir", required=True, help="Output directory for .ipk, .ipk.zip, and SHA256SUMS.txt")
    args = ap.parse_args()

    ver = args.version.lstrip("v")
    sha = args.sha[:8]
    os.makedirs(args.out_dir, exist_ok=True)

    ipk_name = f"enigma2-plugin-softcams-oscam-supercam-aio-cwc_{ver}_all.ipk"
    ipk_path = os.path.join(args.out_dir, ipk_name)
    zip_path = ipk_path + ".zip"

    debian_binary = b"2.0\n"
    control_tgz = build_control_tgz(ver, sha)
    data_tgz = build_data_tgz(args.bins_dir, ver)
    ipk_bytes = build_ar([
        ("debian-binary", debian_binary),
        ("control.tar.gz", control_tgz),
        ("data.tar.gz", data_tgz),
    ])

    with open(ipk_path, "wb") as f:
        f.write(ipk_bytes)

    with zipfile.ZipFile(zip_path, "w", compression=zipfile.ZIP_DEFLATED) as zf:
        zf.write(ipk_path, arcname=ipk_name)

    sums_path = os.path.join(args.out_dir, "SHA256SUMS.txt")
    with open(sums_path, "w", encoding="utf-8") as sf:
        for p in sorted([ipk_path, zip_path]):
            digest = hashlib.sha256(open(p, "rb").read()).hexdigest()
            sf.write(f"{digest}  {os.path.basename(p)}\n")
        for bname in ("oscam-mips", "oscam-arm", "oscam-aarch64"):
            bp = os.path.join(args.bins_dir, bname)
            digest = hashlib.sha256(open(bp, "rb").read()).hexdigest()
            sf.write(f"{digest}  {bname}\n")

    print(f"PACKAGED {ipk_path} ({len(ipk_bytes)} bytes)")
    print(f"PACKAGED {zip_path} ({os.path.getsize(zip_path)} bytes)")
    print(f"WROTE    {sums_path}")


if __name__ == "__main__":
    main()
