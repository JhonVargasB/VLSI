from pathlib import Path
import shutil
r=Path(__file__).resolve().parents[1]
for p in [r/'build',r/'femtoRV/build',r/'experimental/build']:
 if p.is_symlink():raise SystemExit(f'No se elimina enlace: {p}')
 if p.exists():shutil.rmtree(p);print(f'Eliminado: {p.relative_to(r)}')
