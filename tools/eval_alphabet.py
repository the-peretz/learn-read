"""Cross-test each isolated Hebrew utterance against every introductory prompt.
Run .local-reading/bin/python tools/eval_alphabet.py from the repository root.
Only synthetic fixtures may enter this test. Reuse --cache for decision-rule changes.
"""
import argparse
import base64
import json
import os
import pathlib
import subprocess
import sys
import tempfile

for key in ('OPENBLAS_NUM_THREADS','OMP_NUM_THREADS','VECLIB_MAXIMUM_THREADS'):
    os.environ[key]='2'
import numpy as np
import acoustic
from worker import clip_letter
from eval_letters import audio

HARNESS = '''
import Foundation
if CommandLine.arguments.contains("--list") {
    for t in Book.all where t.world == 0 {
        for u in t.units { print(u.text, LetterEval.name(u.text)!) }
    }
} else {
    while let line = readLine() {
        let item = try JSONDecoder().decode([String:String].self,from:Data(line.utf8))
        let decision = LetterEval(item["target"]!,first:item["final"]!,second:item["second"]!,
                                  sound:item["sound"]!,nameSound:item["nameSound"]!)
        if item["voice"] != "yes" { print("hold") }
        else if decision.passes([:]) { print("pass") }
        else if let key = decision.candidate, decision.passes([key:2]) { print("learnable") }
        else { print("hold") }
    }
}
'''

def decode(data):
    return np.frombuffer(base64.b64decode(data),"<i2").astype(np.float32)/32768

def generate(folder, prompts, rate):
    refs = {s:decode(audio(folder,s,135)) for pair in prompts for s in pair}
    cases = [(t,word,kind) for t,name in prompts for word,kind in [(t,"sound"),(name,"name")]]
    cases += [(None,s,"negative") for s in ("דָּג","שָׁלוֹם","", "noise")]
    rng = np.random.default_rng(42)
    rows = []
    for goal, word, kind in cases:
        pcm = (base64.b64encode(rng.normal(0,900,16000).astype('<i2')).decode()
               if word=='noise' else audio(folder,word,rate))
        samples = clip_letter(decode(pcm))
        request = json.dumps({"pcm":pcm})+'\n'+json.dumps({"end":True,"second":True})+'\n'
        output = subprocess.run([sys.executable,'-u','tools/worker.py','--letter'],input=request,text=True,
                                capture_output=True,check=True,timeout=50)
        result = json.loads(output.stdout.strip().splitlines()[-1])
        if not {'voice','final','second'} <= result.keys():
            raise RuntimeError('Incomplete recognition for '+word)
        for target, name in prompts:
            row = dict(result,target=target,word=word,kind=kind,goal=goal or '',
                       sound=acoustic.compare(samples,refs[target]),
                       nameSound=acoustic.compare(samples,refs[name]))
            rows.append(row)
            if goal==target or (not goal and target==prompts[0][0]):
                print(word or 'silence', result['final'], '/',result['second'],
                      row['sound'],row['nameSound'],flush=True)
    return rows

def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--cache',type=pathlib.Path)
    parser.add_argument('--rate',type=int,default=155)
    args=parser.parse_args()
    with tempfile.TemporaryDirectory() as tmp:
        folder=pathlib.Path(tmp)
        src=folder/'main.swift'
        src.write_text(HARNESS)
        binary=folder/'judge'
        files=[str(p) for p in pathlib.Path('Sources/ReadingCore').glob('*.swift')]
        subprocess.run(['xcrun','swiftc','-j','2',*files,src,'-o',binary],check=True,timeout=65)
        prompts=[line.split() for line in subprocess.check_output([binary,'--list'],timeout=5,text=True).splitlines()]
        assert len(prompts)==22
        if args.cache and args.cache.exists():
            cache=json.loads(args.cache.read_text())
            assert cache['rate']==args.rate and cache['prompts']==prompts
            rows=cache['rows']
        else:
            rows=generate(folder,prompts,args.rate)
            if args.cache:
                args.cache.write_text(json.dumps(dict(prompts=prompts,rows=rows,rate=args.rate),ensure_ascii=False))
        results=subprocess.check_output([binary],input=''.join(json.dumps(r)+'\n' for r in rows),timeout=20,text=True).splitlines()
        assert len(results)==len(rows)
        counters={k:[0,0] for k in ['sound','name','wrong']}
        unsafe = 0
        for r,v in zip(rows,results):
            correct=r['goal']==r['target']
            key=r['kind'] if correct else 'wrong'
            counters[key][0]+=int(v=='pass')
            counters[key][1]+=1
            if not correct and v=='learnable': unsafe += 1
            if correct != (v=='pass') or (not correct and v=='learnable'):
                print('miss' if correct else 'wrong',r['target'],r['word'],r['final'],'/',r['second'],r['sound'],r['nameSound'],v)
        print('automatic passes / cases',counters)
        if counters['wrong'][0] or unsafe or counters['name'][0]+counters['sound'][0] < 29:
            raise SystemExit(1)

if __name__=='__main__':
    main()
