"""Tests for tools/version.py, on a copy in a temporary folder (python tools/test_version.py)."""
import os
import shutil
import subprocess
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
ENTRY = "addon.name      = 'imguiscale';\naddon.version   = '%s';\n"


def run(root, *args):
    p = subprocess.run([sys.executable, os.path.join(root, 'tools', 'version.py')] + list(args),
                       capture_output=True, text=True)
    return p.returncode, (p.stdout + p.stderr).strip()


def setup(ver, changelog):
    root = tempfile.mkdtemp()
    os.makedirs(os.path.join(root, 'tools'))
    os.makedirs(os.path.join(root, 'addon', 'imguiscale'))
    shutil.copy(os.path.join(HERE, 'version.py'), os.path.join(root, 'tools'))
    open(os.path.join(root, 'addon', 'imguiscale', 'imguiscale.lua'), 'w', newline='').write(ENTRY % ver)
    open(os.path.join(root, 'CHANGELOG.md'), 'w', newline='').write(changelog)
    return root


def text(root, rel):
    return open(os.path.join(root, rel), newline='').read()


def main():
    fails = []

    def check(name, cond):
        if not cond:
            fails.append(name)

    old = '# Changelog\n\n## 1.4.3 (2026-11-25)\n\n- A fix.\n'
    r = setup('1.4.3', old)
    check('next from a release', run(r, 'next') == (0, '1.4.3.1'))
    check('next adds Unreleased', text(r, 'CHANGELOG.md').startswith('# Changelog\n\n## Unreleased\n\n## 1.4.3'))
    check('next raises the build', run(r, 'next') == (0, '1.4.3.2'))
    check('one Unreleased only', text(r, 'CHANGELOG.md').count('## Unreleased') == 1)
    check('release refuses an empty Unreleased', run(r, 'release', '--minor')[0] != 0)
    check('a build is not packable', run(r, 'packable')[0] == 1)
    t = text(r, 'CHANGELOG.md').replace('## Unreleased\n\n', '## Unreleased\n\n- New.\n\n')
    open(os.path.join(r, 'CHANGELOG.md'), 'w', newline='').write(t)
    check('lines left: not packable', run(r, 'packable')[0] == 1)
    check('a release must be later', run(r, 'release', '--version', '1.4.3')[0] != 0)
    check('three numbers only', run(r, 'release', '--version', '1.5')[0] != 0)
    check('release --minor', run(r, 'release', '--minor') == (0, '1.5.0'))
    t = text(r, 'CHANGELOG.md')
    check('Unreleased renamed', '## Unreleased' not in t and '## 1.5.0 (' in t)
    check('version set', "addon.version   = '1.5.0';" in text(r, 'addon/imguiscale/imguiscale.lua'))
    check('packable', run(r, 'packable')[0] == 0)
    check('notes', run(r, 'notes') == (0, '- New.'))
    check('older notes', run(r, 'notes', '1.4.3') == (0, '- A fix.'))
    shutil.rmtree(r)

    r = setup('1.5.0.3', '# Changelog\r\n\r\n## Unreleased\r\n\r\n- A.\r\n\r\n## 1.5.0 (2026-11-30)\r\n\r\n- B.\r\n')
    check('patch by default', run(r, 'release') == (0, '1.5.1'))
    check('CRLF kept', '\r\n## 1.5.1 (' in text(r, 'CHANGELOG.md'))
    check('major', run(r, 'next') == (0, '1.5.1.1') and run(r, 'release', '--major')[0] != 0)
    shutil.rmtree(r)

    for f in fails:
        print('FAIL', f)
    print('%s: %d failed' % (os.path.basename(__file__), len(fails)))
    return 1 if fails else 0


if __name__ == '__main__':
    sys.exit(main())
