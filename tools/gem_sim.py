"""Python wrapper for tools/gem_sim.c (compiled on first use with gcc)."""
import os, subprocess, tempfile
HERE = os.path.dirname(os.path.abspath(__file__))
BIN = os.path.join(tempfile.gettempdir(), "miniverse_gem_sim")
def ensure_built():
    src = os.path.join(HERE, "gem_sim.c")
    if not os.path.exists(BIN) or os.path.getmtime(BIN) < os.path.getmtime(src):
        tmp = BIN + ".%d" % os.getpid()
        subprocess.check_call(["gcc", "-O2", "-o", tmp, src, "-lm"])
        os.replace(tmp, BIN)
def samples(layout, single, big, player, runs, seed, cap):
    """layout = 64-char string ('#' filled). Returns a list of final scores (stopped at cap)."""
    ensure_built()
    out = subprocess.run([BIN, str(runs), str(seed), player, layout, "%.3f" % single, "%.3f" % big, str(int(cap))], capture_output=True, text=True, check=True).stdout.split()
    return [int(x) for x in out]
