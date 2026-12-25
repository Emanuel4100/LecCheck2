#!/usr/bin/env python3
"""Checks app_he.arb against app_en.arb. Arguments: keys (default: all strings).

ERROR: breaks the app or a firm rule (exit code 1). note: look at it.
"""
import json
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[4]
HEBREW = "app/lib/l10n/app_he.arb"
ENGLISH = "app/lib/l10n/app_en.arb"


class Broken(Exception):
    pass


def parse(text):
    """The message's placeholders, and its plurals/selects as (name, kind, branches)."""
    used, choices = set(), []

    def message(i, nested):
        while i < len(text):
            if text[i] == "}":
                if not nested:
                    raise Broken("a } too many")
                return i
            i = argument(i + 1) if text[i] == "{" else i + 1
        if nested:
            raise Broken("a { isn't closed")
        return i

    def argument(i):
        m = re.compile(r"\s*(\w+)\s*([,}])").match(text, i)
        if not m:
            raise Broken(f"unreadable placeholder at “{text[i - 1:i + 15]}”")
        used.add(m[1])
        i = m.end()
        if m[2] == "}":
            return i
        kind = re.compile(r"\s*(plural|select)\s*,").match(text, i)
        if not kind:
            raise Broken(f"{{{m[1]}, …}} is neither plural nor select")
        i, branches = kind.end(), []
        choices.append((m[1], kind[1], branches))
        while True:
            end = re.compile(r"\s*\}").match(text, i)
            if end:
                break
            branch = re.compile(r"\s*(=\d+|\w+)\s*\{").match(text, i)
            if not branch:
                raise Broken(f"unreadable branch at “{text[i:i + 15]}”")
            branches.append(branch[1])
            i = message(branch.end(), True) + 1
        if len(set(branches)) != len(branches):
            raise Broken("the same branch twice")
        if "other" not in branches:
            raise Broken("no other{…} branch")
        return end.end()

    message(0, False)
    return used, choices


def branch_problems(source, now, name):
    if [c[:2] for c in source] != [c[:2] for c in now]:
        return [f"plurals/selects differ from {name}"]
    found = []
    for (arg, _, before), (_, _, after) in zip(source, now):
        lost = [b for b in before if b not in after]
        if lost:
            found.append(f"{{{arg}}} lost {', '.join(lost)}, which {name} has")
        elif [b for b in after if b in before] != before:
            found.append(f"{{{arg}}} has its branches in another order than {name}")
    return found


def problems(en, he, committed=None):
    try:
        en_used, en_choices = parse(en)
        used, choices = parse(he)
    except Broken as e:
        yield "ERROR", str(e)
        return
    if used != en_used:
        yield "ERROR", f"placeholders {sorted(used)}, English has {sorted(en_used)}"
    for text in branch_problems(en_choices, choices, "the English"):
        yield "ERROR", text
    if committed and committed != he:
        try:
            for text in branch_problems(parse(committed)[1], choices, "the committed Hebrew"):
                yield "ERROR", text
        except Broken:
            pass

    if re.search(r"\b(?!LecCheck\b)L[ae]{1,2}[ck]?-? ?Ch?ee?c?k\b", he, re.I) or re.search(r"לק[- ]?צ['׳]?ק", he):
        yield "ERROR", "the app's name is LecCheck, exactly"
    elif "LecCheck" in en and "LecCheck" not in he:
        yield "note", "the English names LecCheck, the Hebrew doesn't"
    if re.search(r"(?<!של )LecCheck (לא |רק )?(יכולה|מוצאת|נפתחת|נסגרת|קוראת|פתוחה|ממשיכה|תיפתח|שומרת)", he):
        yield "ERROR", "LecCheck is masculine"
    if "  " in he or he != he.strip():
        yield "ERROR", "stray spaces"
    if "..." in he:
        yield "ERROR", "use … for an ellipsis"
    if re.search(r"(?<![א-ת])(של|ל|את|ב)כם(?![א-ת])|(?<![א-ת])אתם(?![א-ת])", he):
        yield "note", "speaks to several people (שלך, not שלכם)"
    if re.search(r"(?<![א-ת])כדאי(?![א-ת])", he):
        yield "note", "כדאי: only if the English suggests"
    if re.search(r"(?<![א-ת])(אנא|הנך|באפשרותך|על מנת|טרם)(?![א-ת])", he):
        yield "note", "stiff word"
    if not choices and len(he) > 1.25 * len(en) and len(he) > 8:
        yield "note", f"longer than the English ({len(he)} and {len(en)} characters): check it fits"


def committed_hebrew():
    shown = subprocess.run(["git", "show", f"HEAD:{HEBREW}"], cwd=ROOT, capture_output=True)
    return json.loads(shown.stdout) if shown.returncode == 0 else {}


def main():
    en, he = (json.loads((ROOT / f).read_text("utf-8")) for f in (ENGLISH, HEBREW))
    before = committed_hebrew()
    keys = sys.argv[1:] or [k for k in en if not k.startswith("@")]
    errors = 0
    for key in keys:
        if key not in en or key not in he:
            found = [("ERROR", "missing in " + ("English" if key not in en else "Hebrew"))]
        else:
            found = problems(en[key], he[key], before.get(key))
        for level, text in found:
            errors += level == "ERROR"
            print(f"{level} {key}: {text}")
    print(f"{len(keys)} strings, {errors} errors")
    return 1 if errors else 0


if __name__ == "__main__":
    sys.exit(main())
