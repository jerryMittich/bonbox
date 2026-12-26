"""Checks that every text in the Swift sources is in all three languages.

    python3 .github/scripts/check_strings.py

Finds literals in L() and in the SwiftUI calls that localize them, turns
interpolations into %@ / %lld like Xcode does, and compares them with the .strings files.
"""
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parents[2]
# Interpolated integers become %lld, everything else %@.
INTEGERS = {"days", "months", "years", "rest", "$0", "covered", "infos.count", "soon"}
CALLS = (r"\bL\(|Text\(|Label\(|Button\(|Section\(|Toggle\(|Picker\(|TextField\(|LabeledContent\(|"
         r"DatePicker\(|navigationTitle\(|period\(|row\(|title: |text: |confirmationDialog\(|alert\(|description\(|feature\(\"[^\"]*\", |"
         r"case \.\w+: |\? |: ")
LITERAL = re.compile(r'"((?:[^"\\]|\\\((?:[^()]|\((?:[^()]|\([^()]*\))*\))*\)|\\.)*)"')
# Not shown or the same in every language.
IGNORE = {"Bonbox", "%lld", "%@", "%@: %@", "EUR", "DemoReceipts", "Deutsch", "English", "Italiano"}


def key(literal):
    def value(match):
        return "%lld" if match.group(1) in INTEGERS else "%@"
    text = re.sub(r"\\\(((?:[^()]|\((?:[^()]|\([^()]*\))*\))*)\)", value, literal)
    return text.replace('\\"', '"')


def used():
    keys = {}
    for path in sorted(ROOT.glob("*/**/*.swift")):
        if "Tests" in path.parts[len(ROOT.parts)] or path.name == "DemoMode.swift":
            continue
        for number, line in enumerate(path.read_text(encoding="utf-8").splitlines(), 1):
            if line.strip().startswith("//"):
                continue
            for call in re.finditer(CALLS, line):
                match = LITERAL.match(line, call.end())
                if match and not re.search(r"systemImage: $|symbol: $|id: $|forKey: $", line[:match.start()]):
                    keys.setdefault(key(match.group(1)), f"{path.relative_to(ROOT)}:{number}")
    # Symbols, separators and links are not texts.
    return {k: v for k, v in keys.items() if k not in IGNORE and re.match(r"[A-Z0-9(%]|until ", k)}


def table(language):
    text = (ROOT / f"Shared/{language}.lproj/Localizable.strings").read_text(encoding="utf-8")
    pairs = re.findall(r'^"((?:[^"\\]|\\.)*)" = "((?:[^"\\]|\\.)*)";$', text, re.M)
    return {k.replace('\\"', '"'): v for k, v in pairs}


def main():
    keys, errors = used(), []
    if "--list" in sys.argv:
        print("\n".join(keys))
        return 0
    for language in ("en", "de", "it"):
        strings = table(language)
        errors += [f"{language}: missing {k!r} ({where})" for k, where in keys.items() if k not in strings]
        errors += [f"{language}: unused {k!r}" for k in strings if k not in keys]
        for k, v in strings.items():
            count = lambda s: sorted(re.findall(r"%(?:\d\$)?(@|lld)", s))
            if count(k) != count(v):
                errors.append(f"{language}: placeholders differ in {k!r}")
    print("\n".join(errors) or f"{len(keys)} texts, all translated.")
    return 1 if errors else 0


if __name__ == "__main__":
    sys.exit(main())
