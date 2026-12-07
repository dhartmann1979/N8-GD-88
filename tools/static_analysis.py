#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
# Copyright (c) 2026 The RadioFoundry Authors
"""Static analysis of core/: the Clang static analyzer (through clang-tidy) and cppcheck, against a baseline.

    tools/static_analysis.py                  analyze core/, fail on a finding the baseline doesn't list
    tools/static_analysis.py --update         write the findings as the new baseline (keeps its comments)
    tools/static_analysis.py --jobs 8 DIR...  more processes; only these directories of core/

core/ is generic C, so it is analyzed as the host tests build it (-I core, hal, drivers and tests/host/out/gen for the
language tables: run `make -C tests/host` first). Files that need the RTOS or a platform header don't compile on the
host and are left out; the firmware build's own warnings cover them.

A finding is keyed without its line number ("file|check|message"), so edits elsewhere in a file don't move it. The
baseline (tools/static_analysis_baseline.txt) lists the findings checked and found harmless, each under a comment that
says why. A new one fails: fix it, or add it there with the reason. Exit status 0 when nothing new is found.
"""
import argparse
import concurrent.futures
import os
import re
import shutil
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
BASELINE = os.path.join(ROOT, "tools", "static_analysis_baseline.txt")

# The analyzer's checks, less the ones about style or the C library's "insecure" functions, and a few clang-tidy
# checks that find real bugs with few false alarms
TIDY_CHECKS = ",".join([
	"-*",
	"clang-analyzer-*",
	"-clang-analyzer-security.insecureAPI.*",
	"-clang-analyzer-optin.performance.Padding",
	"bugprone-sizeof-expression",
	"bugprone-suspicious-memset-usage",
	"bugprone-suspicious-string-compare",
	"bugprone-misplaced-widening-cast",
	"bugprone-suspicious-missing-comma",
	"bugprone-suspicious-semicolon",
	"bugprone-infinite-loop",
	"bugprone-multiple-statement-macro",
])

# cppcheck: its errors, warnings and portability findings, and from its style findings only an index used before its
# bounds check (text[i] && i < n reads one past the end)
CPPCHECK_STYLE_IDS = {"arrayIndexThenCheck"}
CPPCHECK_SKIP_IDS = {"syntaxError", "unknownMacro", "preprocessorErrorDirective", "internalAstError",
		     "missingInclude", "missingIncludeSystem", "normalCheckLevelMaxBranches", "toomanyconfigs",
		     "checkersReport"}

INCLUDES = ["core", "hal", "drivers", "tests/host/out/gen"]
DEFINES = ["CONFIG_FREIFUNK=1", "GFX_INDEXED=1", "CONFIG_FONT_XL=1", "FONT_BOTH", "GFX_MAX_ROWS=320",
	   "GFX_FB_BYTES=(320u*320u*2u)"]

WARN_RE = re.compile(r"^(?P<file>[^:\s]+):(?P<line>\d+):(?P<col>\d+): (?P<sev>warning|error): (?P<msg>.*) \[(?P<check>[^\]]+)\]$")


def sources(dirs):
	out = []
	for d in dirs:
		for base, _, files in os.walk(os.path.join(ROOT, d)):
			out += [os.path.relpath(os.path.join(base, f), ROOT) for f in files if f.endswith(".c")]
	return sorted(out)


def flags():
	return ["-std=gnu11"] + ["-I" + os.path.join(ROOT, i) for i in INCLUDES] + ["-D" + d for d in DEFINES]


def tidy_one(path):
	"""clang-tidy on one file: its findings, or None when the file doesn't compile on the host"""
	r = subprocess.run(["clang-tidy", "-quiet", "--checks=" + TIDY_CHECKS, path, "--"] + flags(), cwd=ROOT,
			   capture_output=True, text=True)
	found = []
	for line in r.stdout.splitlines():
		m = WARN_RE.match(line)
		if not m:
			continue
		if m.group("check") == "clang-diagnostic-error":
			return path, None
		found.append(m)
	return path, found


def run_tidy(files, jobs):
	findings, skipped = [], []
	with concurrent.futures.ThreadPoolExecutor(jobs) as ex:
		for path, found in ex.map(tidy_one, files):
			if found is None:
				skipped.append(path)
				continue
			for m in found:
				findings.append((os.path.relpath(os.path.join(ROOT, m.group("file")), ROOT), int(m.group("line")),
						 m.group("check"), m.group("msg")))
	return findings, skipped


def run_cppcheck(dirs, jobs):
	cmd = ["cppcheck", "-q", "-j", str(jobs), "--std=c11", "--enable=warning,style,portability", "--inline-suppr",
	       "--template={file}|{line}|{id}|{severity}|{message}"]
	cmd += ["-I" + i for i in INCLUDES] + ["-D" + d.replace("(", "").replace(")", "") for d in DEFINES[:1]]
	r = subprocess.run(cmd + dirs, cwd=ROOT, capture_output=True, text=True)
	findings = []
	for line in r.stderr.splitlines():
		parts = line.split("|", 4)
		if len(parts) != 5:
			continue
		path, ln, cid, sev, msg = parts
		if cid in CPPCHECK_SKIP_IDS:
			continue
		if sev in ("style", "performance", "information") and cid not in CPPCHECK_STYLE_IDS:
			continue
		findings.append((os.path.relpath(os.path.join(ROOT, path), ROOT), int(ln) if ln.isdigit() else 0,
				 "cppcheck-" + cid, msg))
	return findings


def key(f):
	return "%s|%s|%s" % (f[0], f[2], f[3])


def read_baseline():
	keys, lines = set(), []
	if os.path.exists(BASELINE):
		with open(BASELINE, encoding="utf-8") as fh:
			lines = fh.read().splitlines()
		keys = {l for l in lines if l and not l.startswith("#")}
	return keys, lines


def main():
	ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
	ap.add_argument("dirs", nargs="*", default=["core"])
	ap.add_argument("--jobs", type=int, default=os.cpu_count() or 2)
	ap.add_argument("--update", action="store_true")
	a = ap.parse_args()
	for tool in ("clang-tidy", "cppcheck"):
		if shutil.which(tool) is None:
			print("static_analysis: %s is not installed" % tool, file=sys.stderr)
			return 2
	if not os.path.isdir(os.path.join(ROOT, "tests/host/out/gen")):
		print("static_analysis: run make -C tests/host first (the language tables)", file=sys.stderr)
		return 2

	files = sources(a.dirs)
	findings, skipped = run_tidy(files, a.jobs)
	findings += run_cppcheck(a.dirs, a.jobs)
	# A header's finding shows once per file that includes it
	by_key = {}
	for f in sorted(findings):
		by_key.setdefault(key(f), f)

	base, lines = read_baseline()
	if a.update:
		comments = [l for l in lines if l.startswith("#")] or ["# Findings of tools/static_analysis.py checked and "
									 "found harmless, one a line, each under a comment "
									 "with the reason"]
		with open(BASELINE, "w", encoding="utf-8") as fh:
			kept = [l for l in lines if l and (l.startswith("#") or l in by_key)]
			new = sorted(k for k in by_key if k not in base)
			fh.write("\n".join((kept or comments) + (["# New: say why each is harmless"] + new if new else [])) + "\n")
		print("static_analysis: baseline written, %d findings" % len(by_key))
		return 0

	new = [by_key[k] for k in sorted(by_key) if k not in base]
	gone = sorted(base - set(by_key))
	print("static_analysis: %d files analyzed (%d left out: need the RTOS or a platform), %d findings, %d in the "
	      "baseline" % (len(files) - len(skipped), len(skipped), len(by_key), len(by_key) - len(new)))
	for k in gone:
		print("  no longer found (remove it from the baseline): " + k)
	for f in new:
		print("%s:%d: %s [%s]" % (f[0], f[1], f[3], f[2]))
	if new:
		print("static_analysis: %d new findings: fix them, or add them to %s with the reason" %
		      (len(new), os.path.relpath(BASELINE, ROOT)))
		return 1
	return 0


if __name__ == "__main__":
	sys.exit(main())
