"""Inspect an owned APK without publishing its bytes or resource values."""
import argparse
import hashlib
import json
from pathlib import Path
import zipfile

parser = argparse.ArgumentParser()
parser.add_argument('apk', type=Path)
parser.add_argument('--output', type=Path, required=True)
args = parser.parse_args()
if not args.apk.is_file():
    result = {'status': 'not_available', 'file': args.apk.name,
              'reason': 'APK not found; no archive inspection performed.'}
    code = 2
else:
    with zipfile.ZipFile(args.apk) as archive:
        names = archive.namelist()
        forbidden = [name for name in names if
                     Path(name).name == 'key.properties' or
                     Path(name).name.startswith('.env') or
                     name.lower().endswith(('.jks', '.keystore', '.p12', '.pfx')) or
                     'serviceaccount' in name.lower().replace('-', '').replace('_', '')]
        result = {'status': 'inspected', 'file': args.apk.name,
                  'sha256': hashlib.sha256(args.apk.read_bytes()).hexdigest(),
                  'size_bytes': args.apk.stat().st_size, 'entry_count': len(names),
                  'manifest_present': 'AndroidManifest.xml' in names,
                  'native_libraries': [name for name in names if name.startswith('lib/')],
                  'forbidden_key_files': forbidden,
                  'limitations': 'File-name checks do not prove absence of secrets in AOT/resources.'}
    code = 1 if forbidden or not result['manifest_present'] else 0
args.output.parent.mkdir(parents=True, exist_ok=True)
args.output.write_text(json.dumps(result, indent=2) + '\n', encoding='utf-8')
print(json.dumps(result, indent=2))
raise SystemExit(code)
