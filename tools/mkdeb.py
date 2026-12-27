#!/usr/bin/env python3
"""Build a .deb without dpkg-deb (pure Python, works on CentOS hosts).

  python3 tools/mkdeb.py <staging_dir> <control_file> <out.deb> <prefix>
Example:
  python3 tools/mkdeb.py stage DEBIAN-control out.deb "var/jb"
Files under staging_dir are packed as <prefix>/<path>.
"""
import io
import os
import sys
import tarfile


def tar_bytes(tar, arcname, content, mode):
    info = tarfile.TarInfo(arcname)
    info.size = len(content)
    info.mode = mode
    info.mtime = 1600000000
    info.uname = info.gname = "root"
    tar.addfile(info, io.BytesIO(content))


def add_tree(tar, root, prefix):
    for base, dirs, files in os.walk(root):
        dirs.sort()
        rel = os.path.relpath(base, root)
        if rel == ".":
            rel = ""
        if rel:
            info = tarfile.TarInfo((prefix + "/" + rel).strip("/"))
            info.type = tarfile.DIRTYPE
            info.mode = 0o755
            info.mtime = 1600000000
            tar.addfile(info)
        for f in sorted(files):
            p = os.path.join(base, f)
            arc = (prefix + "/" + (rel + "/" if rel else "") + f).strip("/")
            with open(p, "rb") as fh:
                data = fh.read()
            mode = 0o755 if arc.endswith(".dylib") else 0o644
            tar_bytes(tar, arc, data, mode)


def ar_member(name, data):
    hdr = name.ljust(16) + "1600000000".ljust(12) + "0".ljust(6) + "0".ljust(6) + "100644".ljust(8) + str(len(data)).ljust(10) + "`\n"
    out = hdr.encode("ascii") + data
    if len(data) % 2:
        out += b"\n"
    return out


def main():
    stage, control_file, out, prefix = sys.argv[1:5]
    with open(control_file, "rb") as fh:
        control = fh.read()
    if not control.endswith(b"\n"):
        control += b"\n"

    buf = io.BytesIO()
    with tarfile.open(fileobj=buf, mode="w:gz") as tar:
        tar_bytes(tar, "./control", control, 0o644)
    control_tgz = buf.getvalue()

    buf = io.BytesIO()
    with tarfile.open(fileobj=buf, mode="w:gz") as tar:
        add_tree(tar, stage, prefix)
    data_tgz = buf.getvalue()

    deb = b"!<arch>\n"
    deb += ar_member("debian-binary", b"2.0\n")
    deb += ar_member("control.tar.gz", control_tgz)
    deb += ar_member("data.tar.gz", data_tgz)
    with open(out, "wb") as fh:
        fh.write(deb)
    print("wrote %s (%d bytes)" % (out, len(deb)))


if __name__ == "__main__":
    main()
