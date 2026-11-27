#!/usr/bin/env python3
"""Build a BSDIFF40 delta without distributing the complete app archive."""
import argparse
import bz2
import hashlib
import json
from pathlib import Path
import plistlib
import struct
import zipfile


def sha(data):
    return hashlib.sha256(data).hexdigest()


def asar(data):
    _, header_size, _, json_size = struct.unpack('<4I', data[:16])
    tree = json.loads(data[16:16 + json_size])
    start = 8 + header_size
    files = {}

    def visit(node, prefix=''):
        for name, entry in node['files'].items():
            rel = f'{prefix}/{name}'.lstrip('/')
            if 'files' in entry:
                visit(entry, rel)
            elif 'offset' in entry and not entry.get('unpacked'):
                offset = start + int(entry['offset'])
                content = data[offset:offset + entry['size']]
                assert sha(content) == entry['integrity']['hash'], rel
                files[rel] = (offset, content)

    visit(tree)
    return start, files


def number(value):
    # BSDIFF40 uses signed-magnitude little endian integers.
    return (abs(value) | ((1 << 63) if value < 0 else 0)).to_bytes(8, 'little')


def delta(old, new):
    _, originals = asar(old)
    new_start, changed = asar(new)
    items = sorted(changed.items(), key=lambda item: item[1][0])
    controls = bytearray()
    differences = bytearray()
    extras = bytearray(new[:new_start])
    first_offset = originals[items[0][0]][0]
    controls.extend(number(0) + number(new_start) + number(first_offset))
    expected_new_offset = new_start
    for i, (name, (new_offset, content)) in enumerate(items):
        assert new_offset == expected_new_offset
        old_offset, original = originals[name]
        n = min(len(content), len(original))
        differences.extend((content[k] - original[k]) & 255 for k in range(n))
        extras.extend(content[n:])
        next_offset = originals[items[i + 1][0]][0] if i + 1 < len(items) else old_offset + n
        controls.extend(number(n) + number(len(content) - n) + number(next_offset - old_offset - n))
        expected_new_offset += len(content)
    assert expected_new_offset == len(new)
    c, d, e = (bz2.compress(bytes(data), 9) for data in (controls, differences, extras))
    return b'BSDIFF40' + number(len(c)) + number(len(d)) + number(len(new)) + c + d + e


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--original', type=Path, required=True, help='Original Google-signed .app')
    parser.add_argument('--candidate', type=Path, required=True, help='Prepared Chinese app.asar')
    parser.add_argument('--manifest', type=Path, required=True, help='Source patch manifest JSON')
    parser.add_argument('--output', type=Path, required=True, help='Destination ZIP')
    args = parser.parse_args()
    root = Path(__file__).resolve().parents[1]
    original = (args.original / 'Contents/Resources/app.asar').read_bytes()
    candidate = args.candidate.read_bytes()
    source = json.loads(args.manifest.read_text())
    assert sha(original) == source['originalAsarSha256']
    assert sha(candidate) == source['candidateAsarSha256']
    patch = delta(original, candidate)
    payload = root / 'payload'
    payload.mkdir(exist_ok=True)
    (payload / 'app.bsdiff').write_bytes(patch)
    metadata = {key: source[key] for key in (
        'appVersion', 'source', 'sourceCommit', 'originalAsarSha256',
        'candidateAsarSha256', 'candidateHeaderSha256', 'changedFiles')}
    metadata.update({
        'packageVersion': '1.0.0', 'platform': 'macOS', 'architecture': 'arm64',
        'deltaSha256': sha(patch), 'deltaBytes': len(patch),
        'originalExecutableSha256': sha((args.original / 'Contents/MacOS/Antigravity').read_bytes()),
    })
    (payload / 'manifest.plist').write_bytes(plistlib.dumps(metadata, sort_keys=True))
    for p in [root / 'bin/antigravity-zh.sh', *root.glob('*.command')]:
        p.chmod(0o755)
    files = [*root.glob('*.command'), root / 'bin/antigravity-zh.sh',
             payload / 'app.bsdiff', payload / 'manifest.plist',
             root / 'README.md', root / 'LICENSE', root / 'THIRD_PARTY_NOTICES.md',
             root / 'LICENSE.community.txt', root / 'VALIDATION.md',
             root / 'tools/build_release.py']
    checksum_lines = [f'{sha(p.read_bytes())}  {p.relative_to(root).as_posix()}' for p in sorted(files)]
    (root / 'SHA256SUMS.txt').write_text('\n'.join(checksum_lines) + '\n')
    files.append(root / 'SHA256SUMS.txt')
    args.output.parent.mkdir(parents=True, exist_ok=True)
    with zipfile.ZipFile(args.output, 'w', zipfile.ZIP_DEFLATED, compresslevel=9) as archive:
        for p in sorted(files):
            archive.write(p, f'Antigravity-ZH-macOS-arm64-{source["appVersion"]}/{p.relative_to(root).as_posix()}')
    print(json.dumps({'zip': str(args.output), 'bytes': args.output.stat().st_size,
                      'sha256': sha(args.output.read_bytes()), 'deltaBytes': len(patch)}, ensure_ascii=False))


if __name__ == '__main__':
    main()
