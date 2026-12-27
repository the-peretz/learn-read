"""Create the public fallback audio with eSpeak NG and the bundled Hebrew Noa clips."""
import json, subprocess, tempfile
from pathlib import Path
app = Path(__file__).resolve().parents[1] / 'App'
out = app/'English'
def convert(src,dest,*filters):
    subprocess.run(['ffmpeg','-y','-v','error','-i',src,*filters,'-threads','1','-ar','22050','-ac','1','-c:a','pcm_s16be',dest],check=True,timeout=20)
with tempfile.TemporaryDirectory() as tmp:
    raw = Path(tmp)/'voice.wav'
    for key,text in [('D','dee'),('dog','dog'),('ball','ball'),('cat','cat'),('sun','sun'),
                     ('give','Give the dog. The ball.'),('the-ball','The ball.'),('the-bone','The bone.')]:
        subprocess.run(['espeak-ng','-v','en-us','-s','130','-w',raw,text],check=True,timeout=10)
        convert(raw,out/('en-'+key+'.aiff'),'-af','adelay=120,apad=pad_dur=0.12')
index = json.loads((app/'Noa/index.json').read_text())
for key,text in [('D','חפשו את האות דִי הקטנה'),('dog','כלב'),('cat','חתול'),('sun','שמש'),
                 ('ball','כדור'),('give','תנו לכלב את הכדור')]:
    convert(app/'Noa'/index[text],out/('he-'+key+'.aiff'))
