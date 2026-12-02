"""Runs every offline test of the mod; exit code 0 = all passed. Usage: python tests/run_all.py"""
import os
import subprocess
import sys

sys.dont_write_bytecode = True

HERE = os.path.dirname(os.path.abspath(__file__))
TESTS = ["test_data.py", "test_scripts.py"]


def main():
    failed = []
    for name in TESTS:
        code = subprocess.call([sys.executable, "-B", os.path.join(HERE, name)])
        if code != 0:
            failed.append(name)
    print("run_all: %s" % ("FAILED: " + ", ".join(failed) if failed else "all passed"))
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
