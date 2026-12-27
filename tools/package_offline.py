"""Stage an offline Apple Silicon app from a Release build and the two installed runtimes.

Run on an Apple Silicon Mac with both setup scripts completed and a Release build.
Use a fresh staging directory on the same APFS volume as the runtime files.

    .local-reading/bin/python -IB tools/package_offline.py .build-game/EnglishAdventure/Build/Products/Release/ReadingGame.app .build-game/Offline
    hdiutil create -srcfolder .build-game/Offline -format UDRW -fs HFS+ -volname "Learn Read" -nospotlight ~/Downloads/ReadingGame-Offline-arm64.dmg

This is a local ad-hoc build. Check the deployment targets of the bundled Homebrew binaries.
"""
from pathlib import Path
import shutil, subprocess, sys, re

def run(*args):
    return subprocess.check_output(args, text=True, timeout=100)

root = Path(__file__).resolve().parents[1]
source, stage = map(lambda x: Path(x).resolve(),sys.argv[1:])
stage.mkdir()
app = stage / 'ReadingGame.app'
run('ditto', source, app)
(stage / 'Applications').symlink_to('/Applications')
resource = app / 'Contents/Resources'
run('python3', root/'tools/render_public_audio.py')
for audio in (root/'App/English').glob('*.aiff'):
    shutil.copy2(audio,resource/'English'/audio.name)
framework = app/'Contents/Frameworks/ReadingCore.framework'
for binary in [app/'Contents/MacOS/ReadingGame', framework/'Versions/A/ReadingCore']:
    run('strip','-S',binary)
run('codesign','--force','--sign','-',framework)
run('plutil','-replace','LSMinimumSystemVersion','-string','26.0',app/'Contents/Info.plist')
rt = resource / 'Runtime'
local = (root / '.local-reading').resolve()
base = Path(run(local/'bin/python','-IB','-c','import sys;print(sys.base_prefix)').strip())
(rt/'bin').mkdir(parents=True)
shutil.copy2(base/'bin/python3.12',rt/'bin/python')
(rt/'lib').mkdir()
shutil.copy2(base/'lib/libpython3.12.dylib',rt/'lib')
ignore = shutil.ignore_patterns('__pycache__','*.pyc','*.pyo','site-packages','.DS_Store')
shutil.copytree(base/'lib/python3.12',rt/'lib/python3.12',ignore=ignore)
shutil.copytree(local/'lib/python3.12/site-packages',rt/'lib/python3.12/site-packages',ignore=ignore)
python_lib = rt/'lib/libpython3.12.dylib'
run('install_name_tool','-id','@rpath/libpython3.12.dylib',python_lib)
run('codesign','--force','--sign','-',python_lib)
for data in (rt/'lib/python3.12').glob('_sysconfigdata*.py'):
    data.write_text(re.sub(r'/Users/[^/]+/\.local/share/uv/python/[a-zA-Z0-9._-]+', '/usr/local',data.read_text()))
for f in ['encoder.int8.onnx','decoder.int8.onnx','joiner.int8.onnx','tokens.txt','heb.traineddata',
          'whisper.bin','English/Qwen3-4B-Q4_K_M.gguf','English/ggml-base.en.bin']:
    (rt/f).parent.mkdir(exist_ok=True)
    run('cp','-c',local/f,rt/f)

# Place both command-line tools, their dependencies and dynamically discovered backends together.
brew = Path('/opt/homebrew/opt')
bin = rt/'English/bin'
bin.mkdir()
licenses = resource/'Notices'
shutil.copytree(root/'Notices',licenses)
for name in ['ggml','llama.cpp','whisper.cpp','libomp','openssl@4']:
    shutil.copy2(next((brew/name).glob('LICENSE*')),licenses/(name+'.txt'))
shutil.copy2(root/'tools/README.md',licenses/'Hebrew.md')
shutil.copy2(root/'README.md',licenses/'ReadingGame.md')
for f in (base/'licenses').glob('*'):
    if f.is_file(): shutil.copy2(f,licenses/('python-'+f.name))
def bundle(src):
    dest = bin/src.name
    if dest.exists(): return
    shutil.copy2(src,dest)
    dest.chmod(0o755)
    edits = []
    if dest.suffix == '.dylib':
        edits += ['-id','@loader_path/'+dest.name]
    if dest.name == 'libggml.0.dylib':
        # Ignore the build machine's backend directory. ggml also searches beside the executable.
        data = dest.read_bytes()
        data = re.sub(rb'/opt/homebrew/Cellar/ggml/[^/\0]+/libexec\0',lambda m: b'/usr/lib'.ljust(len(m[0]),b'\0'),data)
        dest.write_bytes(data)
    for line in run('otool','-L',src).splitlines()[1:]:
        old = line.strip().split(' (compatibility')[0]
        if old.startswith(('/usr/lib/','/System/')): continue
        name = Path(old).name
        if name == dest.name: continue
        if old.startswith('@'):
            dep = next(brew/pkg/'lib'/name for pkg in ['llama.cpp','whisper.cpp','ggml','libomp','openssl@4'] if (brew/pkg/'lib'/name).exists())
        else:
            assert old.startswith('/opt/homebrew/'),old
            dep = Path(old)
        bundle(dep)
        edits += ['-change',old,'@loader_path/'+name]
    for path in set(re.findall(r'cmd LC_RPATH\s+cmdsize \d+\s+path (/opt/homebrew/\S+)',run('otool','-l',src))):
        edits += ['-delete_rpath',path]
    if edits:
        run('install_name_tool',*edits,dest)
    run('codesign','--force','--sign','-',dest)
for f in [brew/'llama.cpp/bin/llama-completion',brew/'whisper.cpp/bin/whisper-cli',*(brew/'ggml/libexec').glob('*.so')]:
    bundle(f)
assert not any(p.is_symlink() for p in rt.rglob('*'))
run('codesign','--force','--sign','-',app)
run('codesign','--verify','--deep','--strict',app)
print(app)
