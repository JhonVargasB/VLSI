"""Valida destinos locales de enlaces Markdown, incluidas imágenes."""
from pathlib import Path
from urllib.parse import unquote,urlsplit
import re,sys
r=Path(__file__).resolve().parents[1];bad=[];total=0
for p in r.rglob('*.md'):
 if '.git'in p.parts or 'build'in p.relative_to(r).parts:continue
 for m in re.finditer(r'!?\[[^\]]*\]\((<[^>]+>|[^\s)]+)(?:\s+"[^"]*")?\)',p.read_text()):
  href=m[1].strip('<>');url=urlsplit(href)
  if url.scheme or href.startswith('#'):continue
  path=unquote(url.path)
  if not path:continue
  dest=p.parent/path;total+=1
  if path.startswith('/')or not dest.exists():bad.append((str(p.relative_to(r)),href))
if bad:
 print('\n'.join(f'{a}: {b}'for a,b in bad));sys.exit(1)
print(f'PASS: {total} enlaces e imágenes locales')
