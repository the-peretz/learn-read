"""Synthetic Hebrew read-aloud checks. Run .local-reading/bin/python tools/eval_phrases.py."""
import contextlib
import io
import json
import pathlib
import subprocess
import tempfile

import worker
from eval_letters import audio

HARNESS = """
import Foundation
if CommandLine.arguments.contains("--list") {
    for t in Book.all where t.world == 0 {
        for u in t.units { print(u.text, LetterEval.phrase(u.text)!) }
    }
} else {
    while let line = readLine() {
        let m = try JSONDecoder().decode([String:String].self,from:Data(line.utf8))
        let a = m["final"]!, b = m["second"]!, sound = m["sound"]!
        let ok = InputCheck(m) == .ok
        if m["kind"] == "letter" {
            let pass = LetterEval.phrasePasses(m["target"]!,first:a,second:b,sound:sound)
            print(ok && pass ? "pass" : "hold")
        } else {
            var r = Review()
            r.assess(m["target"]!,first:a,second:b,comparable:sound == "match")
            print(ok && r.state == .accepted ? "pass" : "hold")
        }
    }
}
"""


def main():
    with tempfile.TemporaryDirectory() as tmp:
        folder = pathlib.Path(tmp)
        src = folder / 'main.swift'
        src.write_text(HARNESS)
        binary = folder / 'judge'
        files = list(pathlib.Path('Sources/ReadingCore').glob('*.swift'))
        subprocess.run(['xcrun','swiftc','-j','2',*files,src,'-o',binary],check=True,timeout=65)
        prompts = subprocess.check_output([binary,'--list'],timeout=5,text=True).splitlines()
        assert len(prompts) == 22
        cases = [(t,phrase,phrase,'letter') for t,phrase in (line.split(' ',1) for line in prompts)]
        target = 'הַדָּג שָׂחָה בַּיָּם.'
        cases += [(target,target,s,'sentence') for s in (target,'הַדָּג שָׂחָה','הַדָּג קָפַץ בַּיָּם.', 'שָׁלוֹם')]
        cases += [('הַ','זֹאת הָאוֹת הֵי',s,'letter') for s in ('זֹאת הָאוֹת', 'זֹאת הָאוֹת גִּימֶל')]
        # Only reuse model weights. Each call creates an independent stream.
        model = worker.load_whisper()
        rows = []
        for goal,reference,spoken,kind in cases:
            pcm = audio(folder,spoken,155)
            ref = audio(folder,reference,135)
            out = io.StringIO()
            with contextlib.redirect_stdout(out):
                worker.recognize(dict(pcm=pcm,reference=ref,end=True,second=True),model=model)
            msg = json.loads(out.getvalue().splitlines()[-1])
            msg.update(kind=kind,target=goal)
            rows.append(json.dumps(msg))
            print(spoken, msg['final'], '/',msg['second'],msg['quality'],msg['sound'],flush=True)
        verdicts = subprocess.check_output([binary],input='\n'.join(rows)+'\n',timeout=10,text=True).splitlines()
        assert len(verdicts)==len(cases)
        misses = []
        for (_,reference,spoken,_),decision in zip(cases,verdicts):
            if spoken != reference:
                assert decision=='hold',spoken
            elif decision != 'pass':
                misses.append(spoken)
        print('Held correct:', misses)
        positives = sum(spoken == reference for _,reference,spoken,_ in cases)
        negatives = len(cases) - positives
        print('Passes:', verdicts.count('pass'), f'/ {positives}. Negatives held: {negatives} / {negatives}')


if __name__ == '__main__':
    main()
