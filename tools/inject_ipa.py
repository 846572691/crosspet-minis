#!/usr/bin/env python3
"""Inject CrossPetMinisBot.dylib into a decrypted Minis Bot IPA (pure Python 3, no deps).

  python3 tools/inject_ipa.py Minis.ipa MinisBot-CrossPet.ipa \
          [--dylib build/CrossPetMinisBot.dylib] [--sign|--no-sign]

Steps: copy the dylib to Payload/<App>.app/Frameworks/, add an
LC_LOAD_DYLIB("@executable_path/Frameworks/CrossPetMinisBot.dylib") command to the
app binary's Mach-O header, drop the stale _CodeSignature, re-zip, and (if
ldid is on PATH) ad-hoc re-sign the main binary.
The input IPA must be a decrypted one (App Store IPAs are FairPlay encrypted).
"""
import os, plistlib, shutil, struct, subprocess, sys, tempfile, zipfile

LC_LOAD_DYLIB = 0x0C
LC_SEGMENT_64 = 0x19
MH_MAGIC_64 = 0xFEEDFACF
FAT_MAGIC = 0xCAFEBABE
FAT_MAGIC_64 = 0xCAFEBABF
DYLIB_INSTALL_NAME = "@executable_path/Frameworks/CrossPetMinisBot.dylib"


def add_load_dylib(buf, path):
    """Return a copy of Mach-O bytes `buf` with an LC_LOAD_DYLIB for `path`."""
    magic = struct.unpack_from("<I", buf, 0)[0]
    if magic in (FAT_MAGIC, FAT_MAGIC_64):
        raise SystemExit("fat binary: thin it first (lipo -thin arm64)")
    if magic != MH_MAGIC_64:
        raise SystemExit("not a 64-bit Mach-O (magic 0x%08x)" % magic)
    ncmds, sizeofcmds = struct.unpack_from("<II", buf, 16)
    raw = path.encode("utf-8") + b"\0"
    cmdsize = (24 + len(raw) + 7) & ~7
    cmd = struct.pack("<IIIIII", LC_LOAD_DYLIB, cmdsize, 24, 0, 0x10000, 0x10000) + raw
    cmd += b"\0" * (cmdsize - len(cmd))

    off, limit = 32, None
    for _ in range(ncmds):
        c, cs = struct.unpack_from("<II", buf, off)
        if c == LC_SEGMENT_64:
            nsects = struct.unpack_from("<I", buf, off + 64)[0]
            so = off + 72
            for _ in range(nsects):
                foff = struct.unpack_from("<I", buf, so + 48)[0]
                size = struct.unpack_from("<Q", buf, so + 40)[0]
                if size > 0 and foff > 0 and (limit is None or foff < limit):
                    limit = foff
                so += 80
        off += cs
    end = 32 + sizeofcmds
    if limit is not None and end + cmdsize > limit:
        raise SystemExit("no room in the Mach-O header: need %d bytes, slack %d" % (cmdsize, limit - end))
    out = bytearray(buf)
    out[end:end] = cmd
    struct.pack_into("<II", out, 16, ncmds + 1, sizeofcmds + cmdsize)
    return bytes(out)


def main():
    argv = sys.argv[1:]
    if len(argv) < 2:
        print(__doc__)
        raise SystemExit(1)
    src, dst = argv[0], argv[1]
    dylib = "build/CrossPetMinisBot.dylib"
    do_sign = True
    i = 2
    while i < len(argv):
        if argv[i] == "--dylib":
            dylib = argv[i + 1]; i += 2
        elif argv[i] == "--sign":
            do_sign = True; i += 1
        elif argv[i] == "--no-sign":
            do_sign = False; i += 1
        else:
            raise SystemExit("unknown argument: " + argv[i])
    if not os.path.isfile(dylib):
        raise SystemExit("dylib not found: " + dylib)
    ldid = shutil.which("ldid") if do_sign else None

    zin = zipfile.ZipFile(src)
    names = zin.namelist()
    apps = sorted({p[1] for p in (n.split("/") for n in names)
                   if len(p) > 2 and p[0] == "Payload" and p[1].endswith(".app")})
    if not apps:
        raise SystemExit("no Payload/*.app in " + src)
    app = apps[0]
    appdir = "Payload/%s/" % app
    info = plistlib.loads(zin.read(appdir + "Info.plist"))
    exe = info.get("CFBundleExecutable")
    binary = appdir + exe
    print("app: %s  executable: %s  bundle: %s" % (app, exe, info.get("CFBundleIdentifier")))

    bin_data = zin.read(binary)
    patched = add_load_dylib(bin_data, DYLIB_INSTALL_NAME)
    print("LC_LOAD_DYLIB added: %s -> %s (+%d bytes)" % (DYLIB_INSTALL_NAME, binary, len(patched) - len(bin_data)))

    tmpdir = tempfile.mkdtemp(prefix="cpminis-")
    tmpbin = os.path.join(tmpdir, exe)
    with open(tmpbin, "wb") as fh:
        fh.write(patched)
    if ldid:
        subprocess.check_call([ldid, "-S", tmpbin])
        with open(tmpbin, "rb") as fh:
            patched = fh.read()
        print("re-signed main binary with", ldid)
    else:
        print("ldid not found — binary left unsigned (re-sign the IPA in ESign/Sideloadly/TrollStore)")

    dylib_entry = appdir + "Frameworks/CrossPetMinisBot.dylib"
    with open(dylib, "rb") as fh:
        dylib_data = fh.read()
    out = zipfile.ZipFile(dst, "w", zipfile.ZIP_DEFLATED)
    for zi in zin.infolist():
        n = zi.filename
        if n.startswith(appdir + "_CodeSignature/"):
            continue                       # stale signature: dropped
        data = zin.read(n)
        if n == binary:
            data = patched
        zi.compress_type = zipfile.ZIP_DEFLATED
        out.writestr(zi, data)
    di = zipfile.ZipInfo(dylib_entry, date_time=(2025, 1, 1, 0, 0, 0))
    di.external_attr = 0o100644 << 16
    di.compress_type = zipfile.ZIP_DEFLATED
    out.writestr(di, dylib_data)
    out.close()
    zin.close()
    shutil.rmtree(tmpdir, ignore_errors=True)
    print("wrote %s (%.1f MB)" % (dst, os.path.getsize(dst) / 1e6))


if __name__ == "__main__":
    main()
