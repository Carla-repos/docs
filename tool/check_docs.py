#!/usr/bin/env python3
"""Runs every example of the site and compares it with the output shown to the reader.

    python3 tool/check_docs.py            all of them (less than a minute)
    python3 tool/check_docs.py eva home   only these books

The examples are the fenced blocks of assets/docs/*.md and of lib/home_examples.dart. What comes
after a `|` in the line of a fence is for this script and isn't shown on the site:

    save            only write the file, for the next blocks of the section
    append          add it to the end of the file of the project
    fails           it has to fail, with the text of the output
    libs:runa       libraries of a C, C++ or Morgana program
    target:, board: build for this target, don't run
    asm             only generate and assemble the code (Morgana)
    run:a::b x=1    runner and arguments of a Sake file
    run             run this shell block; `forever` stops it after some seconds

A block ```output after an example is what it has to print. Sections run in parallel, each one in
its own Carla project. Needs Carla in ~/.carla, gcc, and the headers of Runa and Eva: set
RUNA_INCLUDE and EVA_INCLUDE if they aren't in ~/Documents.
"""
import os, re, shutil, subprocess, sys, tempfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
HOME = Path.home()
BIN = HOME / ".carla/bin"
INCLUDE = [os.environ.get("RUNA_INCLUDE", HOME / "Documents/runa/include"),
           os.environ.get("EVA_INCLUDE", HOME / "Documents/eva/includes")]
ENV = {**os.environ, "PATH": f"{BIN}:{os.environ['PATH']}"}
ENV.pop("COFFEE_HOST", None), ENV.pop("COFFEE_PORT", None)
LINK = [*(f"-I{i}" for i in INCLUDE), f"-L{BIN}", f"-Wl,-rpath,{BIN}", "-Wl,--allow-shlib-undefined"]
NOT_CODE = {"output", "text", "json"}


def run(cmd, cwd, seconds=60):
    """Exit status (None if it was stopped), stdout and stderr."""
    try:
        p = subprocess.run([str(c) for c in cmd], cwd=cwd, env=ENV, timeout=seconds,
                           stdin=subprocess.DEVNULL, capture_output=True)
        return p.returncode, p.stdout.decode(errors="replace"), p.stderr.decode(errors="replace")
    except subprocess.TimeoutExpired as e:
        return None, (e.stdout or b"").decode(errors="replace"), (e.stderr or b"").decode(errors="replace")


def clean(text):
    text = re.sub(r"\x1b\[[0-9;?]*[A-Za-z]", "", text)
    return "\n".join(l.rstrip() for l in text.strip().splitlines())


def full_program(code):
    """A short example as a whole program. lib/code_view.dart has the same function."""
    top, body = code.split("-- in main\n", 1)
    head = '..@import("basic");\nconst io := @import("stdio");\n\n'
    top = top.strip() + "\n\n" if top.strip() else ""
    body = "".join(f"    {l}\n" if l.strip() else "\n" for l in body.strip("\n").split("\n"))
    return f"{head}{top}@_start\nint main = fn() {{\n{body}    0\n}}\n"


class Block:
    def __init__(self, lang, file, options, code, where):
        self.lang, self.file, self.options, self.code, self.where = lang, file, options, code + "\n", where
        self.output = None

    def has(self, name):
        return name in self.options

    def get(self, name, default=None):
        return next((o.split(":", 1)[1] for o in self.options if o.startswith(name + ":")), default)


def sections(name, text):
    """[(title, [Block])]"""
    out, lines, i = [], text.split("\n"), 0
    while i < len(lines):
        if lines[i].startswith("```"):
            info, _, options = lines[i][3:].partition("|")
            end = next(k for k in range(i + 1, len(lines)) if lines[k].startswith("```"))
            words = info.split() or ["text"]
            file = next((w[5:] for w in words if w.startswith("file:")), None)
            block = Block(words[0], file, options.split(), "\n".join(lines[i + 1:end]), f"{name}:{i + 1}")
            if block.lang == "output":
                out[-1][1][-1].output = clean(block.code)
            else:
                out[-1][1].append(block)
            i = end
        elif lines[i].startswith("# "):
            out.append((lines[i][2:], []))
        i += 1
    return out


class Section:
    def __init__(self, base, title, blocks):
        self.dir = Path(tempfile.mkdtemp(dir=base / "sections"))
        shutil.copytree(base / "project", self.dir, dirs_exist_ok=True)
        self.base, self.title, self.blocks = base, title, blocks

    def write(self, name, text, mode="w"):
        path = self.dir / name
        path.parent.mkdir(parents=True, exist_ok=True)
        with open(path, mode) as f:
            f.write(text)
        return path

    def check(self):
        return [(b, *self.safe(b)) for b in self.blocks if b.lang not in NOT_CODE]

    def safe(self, b):
        try:
            return self.one(b)
        except Exception as e:
            return False, f"{type(e).__name__}: {e}"

    def one(self, b):
        if b.has("save") or b.has("append") or (b.lang == "carla" and b.file and "@_start" not in b.code
                                                and "-- in main" not in b.code):
            self.write(b.file, b.code, "a" if b.has("append") else "w")
            return None, "used by the next example"
        kind = getattr(self, b.lang, None)
        if kind is None:
            return False, f"no check for the language {b.lang}"
        status, text = kind(b)
        if status == "skip":
            return None, text
        text = clean(text)
        if b.has("fails"):
            ok = status != 0 and b.output in text
        elif b.has("forever"):
            ok = b.output in text
        else:
            exit_text = f"[exit {status}]"
            if b.output and b.output.endswith("]") and "[exit " in b.output:
                text, status = clean(f"{text}\n{exit_text}"), 0
            ok = status == 0 and (b.output is None or b.output == text)
        return ok, "" if ok else f"status {status}\n--- expected\n{b.output}\n--- got\n{text[-1500:]}"

    # one function for each language: (status, text)
    def carla(self, b):
        short = "-- in main" in b.code
        self.write("src/main.crl", full_program(b.code) if short else b.code)
        shutil.rmtree(self.dir / "target", ignore_errors=True)
        cmd = ["carla", "build"]
        if b.get("target"):
            cmd += ["-t", b.get("target")]
            if b.get("board"):
                cmd += ["-M", b.get("board")]
        code, out, err = run(cmd, self.dir)
        made = [p for p in (self.dir / "target").rglob("*") if p.name in ("bin", "avr.hex")]
        if code or not made:
            return code or 1, out + err
        if b.get("target"):
            return 0, ""
        code, out, err = run([made[0]], self.dir, 20)
        return code, out

    def lua(self, b):
        code, out, err = run([self.base / "runa", self.write("try/main.lua", b.code)], self.dir, 20)
        return code or int("Fatal" in out + err), out

    def eva(self, b):
        fields, ns, depth = [], "root", 0
        for line in b.code.split("\n"):
            if line.startswith("@"):
                ns = line[1:].strip()
            elif depth == 0 and re.match(r"\w+:", line):
                fields.append((ns, line.split(":")[0]))
            depth += sum(line.count(c) for c in "{[(") - sum(line.count(c) for c in "}])")
        if b.output:
            shown = [l.split(":")[0] for l in b.output.split("\n")]
            fields = [f for f in fields if f[1] in shown]
        args = [a for f in fields for a in f]
        code, out, err = run([self.base / "eva", self.write("try/config.eva", b.code), *args], self.dir, 20)
        return code, out

    def morgana(self, b):
        libs = b.get("libs", "")
        out = self.dir / "try/out"
        shutil.rmtree(out, ignore_errors=True)
        out.mkdir(parents=True)
        target = b.get("target", "x86_64-linux")
        code, text, err = run([self.base / "morgana", self.write("try/main.morg", b.code), out, target,
                               self.base / "project/Sake", "arduino" if "avr" in target else "", "native-bin", libs], self.dir)
        if b.has("asm"):
            asm = next(out.glob("*.[sS]"))
            code, text, err = run(["avr-gcc", "-mmcu=atmega328p", "-c", asm, "-o", out / "a.o"], self.dir)
            return code, text + err
        if not (out / "bin").exists():
            return 1, text + err
        code, text, err = run([out / "bin"], self.dir, 20)
        return code, text

    def c(self, b, compiler="gcc"):
        src = self.write(b.file or "main." + b.lang, b.code)
        libs = [f"-l{l}" for l in b.get("libs", "").split(",") if l]
        whole = "main(" in b.code
        code, out, err = run([compiler, "-w", *([] if whole else ["-c"]), src, *LINK, *libs, "-o", "program"], self.dir)
        if code or not whole or (b.output is None):
            return code, out + err
        code, out, err = run([self.dir / "program"], self.dir, 20)
        return code, out

    def cpp(self, b):
        return self.c(b, "g++")

    def sake(self, b):
        file = self.write("try/Sake", b.code)
        if b.get("save") == "avr" or not b.get("run"):
            # no runner to call here: a runner that doesn't exist makes Samar read the whole file
            code, out, err = run([self.base / "samar", file, "none::none::none"], self.dir, 20)
            bad = re.search(r"(?i)unexpected|syntax|panicked", out + err)
            return (1, out + err) if bad else (0, "")
        args = [a for o in b.options if "=" in o for a in o.split("=", 1)]
        code, out, err = run([self.base / "samar", file, b.get("run"), *args], self.dir, 20)
        return code, err + out

    def shell(self, b):
        if not b.has("run"):
            return "skip", "shell, not run"
        code, out, err = run(["bash", "-ec", b.code.replace("cc compiler.c", "cc -w -Wl,--allow-shlib-undefined compiler.c")],
                             self.dir, 6 if b.has("forever") else 100)
        return code, out + (err if code else "")


def main():
    sources = {p.stem: p.read_text() for p in sorted((ROOT / "assets/docs").glob("*.md"))}
    home = ROOT / "lib/home_examples.dart"
    if home.exists():
        sources["home"] = "\n".join(re.findall(r"r'''\n(.*?)'''", home.read_text(), re.S))
    names = sys.argv[1:] or list(sources)
    with tempfile.TemporaryDirectory(prefix="check-docs-") as tmp:
        base = Path(tmp)
        (base / "sections").mkdir()
        (base / "project").mkdir()
        run(["carla", "init"], base / "project")
        for host, lib in (("runa", "runa"), ("eva", "eva"), ("morgana", "morgana"), ("samar", "samar")):
            code, out, err = run(["gcc", "-w", ROOT / f"tool/hosts/{host}_host.c", *LINK, f"-l{lib}", "-o", base / host], base)
            if code:
                sys.exit(f"{host}_host.c: {err}")
        # the flags of the AVR come from the docs of Sake
        work = [Section(base, t, b) for n in names for t, b in sections(n, sources[n])]
        for t, blocks in sections("sake", sources["sake"]):
            for b in blocks:
                if b.get("save") == "avr":
                    for s in work:
                        if any(x.lang == "carla" and "avr" in x.get("target", "") for x in s.blocks):
                            s.write("Sake", b.code)
        with ThreadPoolExecutor(max(2, (os.cpu_count() or 4) // 2)) as pool:
            results = [r for rs in pool.map(Section.check, work) for r in rs]
    failed = [r for r in results if r[1] is False]
    passed = [r for r in results if r[1]]
    for b, _, text in failed:
        print(f"\nFAILED {b.where} ({b.lang})\n{text}")
    print(f"\n{len(passed)} passed, {len(failed)} failed")
    for reason in sorted({r[2] for r in results if r[1] is None}):
        print(f"{sum(r[1] is None and r[2] == reason for r in results)} {reason}: "
              + ", ".join(r[0].where for r in results if r[1] is None and r[2] == reason))
    sys.exit(bool(failed))


if __name__ == "__main__":
    main()
