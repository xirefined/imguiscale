"""imguiscale's version and changelog, for tools/release.sh (run with Python 3 from anywhere).

Versions: a release is three numbers (1.5.0); a build between releases is the last release and a fourth number, which
each change on main raises (1.5.0.1, 1.5.0.2). The version lives in the addon's entry (addon.version); the zip's
name reads it from there.

  version.py current             the version
  version.py next                a change on main: the build number raised (1.5.0 -> 1.5.0.1 -> 1.5.0.2), and an
                                 empty "## Unreleased" made at the top of CHANGELOG.md if there is none
  version.py release [--minor | --major | --version X]
                                 the release: X (by default the next patch: 1.5.0.3 -> 1.5.1), "## Unreleased" renamed
                                 "## X (date)", X set in the entry. Refuses with "## Unreleased" missing or empty.
  version.py packable            0 when the version is a release and "## Unreleased" has no lines; else says why, 1
  version.py notes [X]           version X's CHANGELOG section (by default the current version's), for a release's notes
"""
import datetime
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ENTRIES = (('addon/imguiscale/imguiscale.lua', 'addon.version'),)
CHANGELOG = 'CHANGELOG.md'
RELEASE = re.compile(r'^\d+\.\d+\.\d+$')
BUILD = re.compile(r'^\d+\.\d+\.\d+\.\d+$')


def read(rel):
    with open(os.path.join(ROOT, rel), newline='', encoding='utf-8') as f:
        return f.read()


def write(rel, text):
    with open(os.path.join(ROOT, rel), 'w', newline='', encoding='utf-8') as f:
        f.write(text)


def line_re(key):
    return re.compile(r"^(%s\s*=\s*')([^']+)(')" % re.escape(key), re.M)


def current():
    found = []
    for rel, key in ENTRIES:
        m = line_re(key).search(read(rel))
        if not m:
            sys.exit('no %s in %s' % (key, rel))
        found.append(m.group(2))
    if len(set(found)) != 1:
        sys.exit('the versions differ: %s' % ', '.join(found))
    v = found[0]
    if not (RELEASE.match(v) or BUILD.match(v)):
        sys.exit('not a version: %s (three numbers, or four for a build)' % v)
    return v


def set_version(v):
    for rel, key in ENTRIES:
        text = read(rel)
        new, n = line_re(key).subn(lambda m: m.group(1) + v + m.group(3), text, count=1)
        assert n == 1
        write(rel, new)


def unreleased(text):
    """(heading start, heading end, body end) of the "## Unreleased" section, or None if there is no such heading"""
    m = re.search(r'^## Unreleased[ \t]*\r?$', text, re.M)
    if not m:
        return None
    nxt = re.search(r'^## ', text[m.end():], re.M)
    return m.start(), m.end(), (m.end() + nxt.start()) if nxt else len(text)


def has_lines(text, sec):
    return sec is not None and text[sec[1]:sec[2]].strip() != ''


def section(text, v):
    m = re.search(r'^## %s \([^)]*\)[ \t]*\r?$' % re.escape(v), text, re.M)
    if not m:
        return None
    nxt = re.search(r'^## ', text[m.end():], re.M)
    return text[m.end():(m.end() + nxt.start()) if nxt else len(text)].strip()


def main(args):
    cmd = args[0] if args else 'current'
    if cmd == 'current':
        print(current())
    elif cmd == 'next':
        v = current()
        parts = v.split('.')
        v2 = '.'.join(parts + ['1']) if len(parts) == 3 else '.'.join(parts[:3] + [str(int(parts[3]) + 1)])
        set_version(v2)
        text = read(CHANGELOG)
        if unreleased(text) is None:
            nl = '\r\n' if '\r\n' in text else '\n'
            m = re.search(r'^## ', text, re.M)
            at = m.start() if m else len(text)
            text = text[:at] + '## Unreleased' + nl + nl + text[at:]
            write(CHANGELOG, text)
        print(v2)
    elif cmd == 'release':
        v = current()
        a, b, c = (int(x) for x in v.split('.')[:3])
        if '--version' in args:
            x = args[args.index('--version') + 1]
        elif '--major' in args:
            x = '%d.0.0' % (a + 1)
        elif '--minor' in args:
            x = '%d.%d.0' % (a, b + 1)
        else:
            x = '%d.%d.%d' % (a, b, c + 1)
        if not RELEASE.match(x):
            sys.exit('a release is three numbers: %s' % x)
        if [int(p) for p in x.split('.')] <= [int(p) for p in v.split('.')[:3]]:
            sys.exit('%s is not after %s' % (x, v))
        text = read(CHANGELOG)
        sec = unreleased(text)
        if not has_lines(text, sec):
            sys.exit('nothing to release: "## Unreleased" in CHANGELOG.md is missing or empty')
        if re.search(r'^## %s[ (]' % re.escape(x), text, re.M):
            sys.exit('CHANGELOG.md already has a %s section' % x)
        head = '## %s (%s)' % (x, datetime.date.today().isoformat())
        write(CHANGELOG, text[:sec[0]] + head + text[sec[1]:])
        set_version(x)
        print(x)
    elif cmd == 'packable':
        v = current()
        if not RELEASE.match(v):
            print('%s is a build, not a release: make one with tools/release.sh release' % v)
            return 1
        text = read(CHANGELOG)
        if has_lines(text, unreleased(text)):
            print('CHANGELOG.md has lines under "## Unreleased": they are not in %s' % v)
            return 1
        if section(text, v) is None:
            print('CHANGELOG.md has no "## %s (date)" section' % v)
            return 1
    elif cmd == 'notes':
        v = args[1] if len(args) > 1 else current()
        s = section(read(CHANGELOG), v)
        if s is None:
            sys.exit('CHANGELOG.md has no "## %s (date)" section' % v)
        print(s.replace('\r\n', '\n'))
    else:
        sys.exit(__doc__)
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
