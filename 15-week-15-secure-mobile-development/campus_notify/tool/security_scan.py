"""Keyword locations only: potential values must never reach evidence output."""
from pathlib import Path
import hashlib
import json
import re

app = Path(__file__).resolve().parents[1]
review = {
    'ai/ai_service.dart': 'Runtime BYOK/secure-storage names; no embedded Gemini credential.',
    'data/api_client.dart': 'Bearer variable/interceptor; endpoint policy reviewed.',
    'data/auth_repository.dart': 'Backend JSON field names, not literal live credentials.',
    'data/token_store.dart': 'Token storage contract and fixed exception message; no credential values.',
    'data/secure_token_store.dart': 'Secure-storage runtime key names, pair writes, best-effort cleanup; no embedded credentials.',
    'features/chat_screen.dart': 'User input handling; hidden key/password field.',
    'firebase_options.dart': 'Public Firebase client identifiers; not a private service-account key.',
    'pages/login_page.dart': 'Form controllers and dynamic input references.',
    'providers/auth_provider.dart': 'Session verification and provider names.',
    'services/push_service.dart': 'FCM runtime token callback; value not printed.',
}
matches = []
for file in sorted((app / 'lib').rglob('*.dart')):
    content = file.read_text(encoding='utf-8')
    lines = [i for i, line in enumerate(content.splitlines(), 1)
             if re.search(r'(api[_-]?key|secret|password|token)', line, re.I)]
    if lines:
        name = file.relative_to(app / 'lib').as_posix()
        matches.append({'file': 'lib/' + name, 'lines': lines,
                        'sha256': hashlib.sha256(file.read_bytes()).hexdigest(),
                        'context_review': review.get(name, 'Needs contextual review')})
result = {'method': 'case-insensitive keyword scan of lib; values excluded',
          'limitations': 'Not an entropy scan, SCA, binary audit, or proof that secrets are absent.',
          'matches': matches}
out = app.parent / 'docs/sensitive-scan.json'
out.write_text(json.dumps(result, indent=2) + '\n', encoding='utf-8')
print(f'Keyword scan: {len(matches)} files; locations and contextual classifications only.')
