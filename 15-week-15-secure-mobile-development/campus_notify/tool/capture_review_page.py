"""Render measured evidence as a local page for an authentic browser screenshot."""
from pathlib import Path
import html
import json

root = Path(__file__).resolve().parents[2]
data = json.loads((root / 'docs/verification.json').read_text(encoding='utf-8'))
audit_file = root / 'docs/apk-audit.json'
apk = json.loads(audit_file.read_text(encoding='utf-8')) if audit_file.exists() else {'status': 'pending'}
checks = data['checks']
rows = [
    ('SEC-001', 'Local mock session / token presence', 'HTTPS backend + restored-session verification', 'Client tests passed; live backend pending'),
    ('SEC-002', 'Bearer added without origin policy', 'HTTPS / exact origin before credential read', 'Cross-origin/HTTP blocked; wire TLS pending'),
    ('SEC-003', 'deleteAll resets quota; cache before key check', 'Delete only credentials; require key before cache', 'Quota retained; removed key denies cache'),
    ('SEC-004', 'Raw errors/context and provider messages', 'Fixed messages + safe application frames', 'Canary not forwarded; SDK metadata pending'),
    ('SEC-005', 'Backup/extraction not explicitly excluded', 'Backup/extraction exclusion + network policy', 'Compiled manifest verified; device transfer pending'),
    ('SEC-008', 'Advertising permissions in first APK', 'Remove AD_ID / AdServices; disable ad-id collection', 'Final APK: absent; other metadata pending'),
]
table = ''.join('<tr>' + ''.join('<td>'+html.escape(x)+'</td>' for x in row) + '</tr>' for row in rows)
apk_label = 'APK ZIP inspected' if apk['status'] == 'inspected' else 'APK: ' + apk['status']
apk_detail = (f"Entries: {apk.get('entry_count', 'N/A')} | Private-key file matches: "
              f"{len(apk.get('forbidden_key_files', []))}" if apk['status'] == 'inspected' else 'No archive-inspection claim')
page = f'''<!doctype html><html lang="en"><meta charset="utf-8"><title>Campus Notify security evidence</title>
<style>body{{font:18px Segoe UI,sans-serif;background:#f3f6fa;color:#16283a;margin:0;padding:48px}}h1{{margin:8px 0 12px;font-size:36px}}.kicker{{color:#546b82;font-weight:700;letter-spacing:2px}}.cards{{display:flex;gap:18px;margin:28px 0}}.card{{background:white;border:1px solid #d3dfe9;border-radius:12px;padding:22px;flex:1}}.value{{font-size:32px;color:#145d4e;font-weight:700}}table{{border-collapse:collapse;background:white;width:100%;font-size:16px}}th,td{{border:1px solid #d3dfe9;padding:16px;text-align:left;vertical-align:top}}th{{background:#183d5b;color:white}}.hold{{background:#fff1d8;border-left:6px solid #be7514;padding:20px;margin-top:24px}}small{{display:block;font-size:15px;color:#52677a;margin-top:16px;overflow-wrap:anywhere}}</style>
<div class="kicker">ACTUAL LOCAL REVIEW EVIDENCE / WEEK 15</div><h1>Campus Notify — Security hardening</h1>
<div>Version {html.escape(data['version'])} | Source review and Flutter test runtime | No physical Android device connected</div>
<div class="cards"><div class="card"><div class="value">{checks['test']['passed']} passed</div>Unit/widget regression</div>
<div class="card"><div class="value">Analyze: exit {checks['analyze']['exit_code']}</div>Fatal infos enabled</div>
<div class="card"><div class="value">{html.escape(apk_label)}</div>{html.escape(apk_detail)}</div></div>
<table><thead><tr><th>ID</th><th>Before</th><th>After</th><th>Evidence / limit</th></tr></thead><tbody>{table}</tbody></table>
<div class="hold"><b>Production decision: HOLD</b><br>Account-isolated notes, live backend authorization, native storage/TLS/backup tests, and monitoring privacy review remain open.</div>
<small>This is a screenshot of a local evidence document generated from verification.json and apk-audit.json. It is not a mobile-device or Firebase-dashboard screenshot.<br>Source fingerprint: {html.escape(data['source_tree_sha256'])}</small></html>'''
(root / 'screenshots/review-evidence.html').write_text(page, encoding='utf-8')
print('Local evidence page generated from measured results; no personal data or credential values.')
