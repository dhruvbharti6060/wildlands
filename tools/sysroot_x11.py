#!/usr/bin/env python3
"""Download Ubuntu 24.04 .deb packages for Xvfb + Mesa (llvmpipe) into a local
sysroot, without root. Used only for desktop screenshot rendering, not by the game."""
import gzip, io, os, re, subprocess, sys, urllib.request

ROOT = "/tmp/wl/sysroot"
DEBS = os.path.join(ROOT, "debs")
os.makedirs(DEBS, exist_ok=True)

MIRRORS = [
    "http://archive.ubuntu.com/ubuntu",
    "http://security.ubuntu.com/ubuntu",
]
SUITES = ["noble", "noble-updates", "noble-security"]
COMPS = ["main", "universe"]

packages = {}
provides = {}
for mirror in MIRRORS[:1]:
    for suite in SUITES:
        for comp in COMPS:
            url = f"{mirror}/dists/{suite}/{comp}/binary-amd64/Packages.gz"
            try:
                raw = urllib.request.urlopen(url, timeout=60).read()
            except Exception as e:  # noqa
                print("skip", url, e)
                continue
            data = gzip.decompress(raw).decode("utf-8", "replace")
            for block in data.split("\n\n"):
                name = fn = None
                deps = ""
                prov = ""
                for line in block.split("\n"):
                    if line.startswith("Package: "):
                        name = line[9:].strip()
                    elif line.startswith("Filename: "):
                        fn = line[10:].strip()
                    elif line.startswith("Depends: "):
                        deps = line[9:].strip()
                    elif line.startswith("Provides: "):
                        prov = line[10:].strip()
                if name and fn:
                    # later suites override earlier ones
                    packages[name] = (fn, deps)
                    for p in prov.split(","):
                        p = p.strip().split(" ")[0]
                        if p:
                            provides.setdefault(p, name)
            print("loaded", suite, comp, len(packages))

def installed(pkg):
    for d in ("/usr/lib/x86_64-linux-gnu", "/lib/x86_64-linux-gnu", "/usr/lib", "/lib", "/usr/bin", "/bin", "/usr/share"):
        pass
    # check dpkg status database
    out = subprocess.run(["dpkg-query", "-W", "-f=${Status}", pkg], capture_output=True, text=True)
    return "install ok installed" in out.stdout

roots = sys.argv[1:] + ["xvfb", "x11-xkb-utils", "xkb-data", "libgl1-mesa-dri", "libglx-mesa0",
         "libgl1", "libegl1", "libegl-mesa0", "libglvnd0", "libgbm1", "libfontconfig1",
         "libx11-6", "libxcursor1", "libxinerama1", "libxrandr2", "libxi6", "libxext6"]
queue = list(roots)
seen = set()
need = []
while queue:
    pkg = queue.pop(0)
    if pkg in seen:
        continue
    seen.add(pkg)
    if pkg not in packages:
        if pkg in provides:
            pkg = provides[pkg]
            if pkg in seen:
                continue
            seen.add(pkg)
        else:
            print("NOT FOUND in index:", pkg)
            continue
    if installed(pkg):
        continue
    fn, deps = packages[pkg]
    need.append((pkg, fn))
    for dep in deps.split(","):
        dep = dep.strip()
        if not dep:
            continue
        alt = [a.strip() for a in dep.split("|")]
        picked = None
        for a in alt:
            an = re.split(r"[ (:]", a)[0]
            if installed(an) or an in seen:
                picked = None
                break
            if an in packages or an in provides:
                picked = an
                break
        if picked:
            queue.append(picked)

print("need", len(need), "packages")
for pkg, fn in need:
    out = os.path.join(DEBS, os.path.basename(fn))
    if not os.path.exists(out):
        url = "http://archive.ubuntu.com/ubuntu/" + fn
        print("get", pkg, fn)
        try:
            urllib.request.urlretrieve(url, out)
        except Exception as e:  # noqa
            print("FAIL", url, e)
            continue
    subprocess.run(["dpkg-deb", "-x", out, ROOT], check=True)
print("DONE")
