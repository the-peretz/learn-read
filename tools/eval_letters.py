"""Run from the project root with python3 tools/eval_letters.py on a configured Mac."""
import base64
import json
import pathlib
import subprocess
import tempfile
import wave

CASES = [("אַ", True), ("אָלֶף", True), ("אָה", True), ("אֵ", False),
         ("אִי", False), ("בָּ", False), ("בֵּית", False), ("דָּג", False), ("", False)]
HARNESS = '''
import Foundation
while let line = readLine() {
    let item = try JSONDecoder().decode([String:String].self,from:Data(line.utf8))
    let decision = LetterEval("אַ",first:item["final"] ?? "",second:item["second"] ?? "",
                              sound:item["sound"] ?? "",nameSound:item["nameSound"] ?? "")
    print(item["voice"] == "yes" && decision.passes([:]) ? "pass" : "hold")
}
'''

def audio(folder, text, rate):
    if not text:
        return base64.b64encode(bytes(32000)).decode()
    path = folder / "speech.wav"
    subprocess.run(["/usr/bin/say","-v","Carmit","-r",str(rate),"-o",path,
                    "--data-format=LEI16@16000",text],check=True,timeout=10)
    with wave.open(str(path)) as f:
        return base64.b64encode(f.readframes(f.getnframes())).decode()

def main():
    with tempfile.TemporaryDirectory() as tmp:
        folder = pathlib.Path(tmp)
        swift = folder / "main.swift"
        swift.write_text(HARNESS)
        binary = folder / "judge"
        files = [f"Sources/ReadingCore/{name}.swift" for name in ("Adventure","LetterEval","Reading","Review","Route")]
        subprocess.run(["xcrun","swiftc","-j","2",*files,swift,"-o",binary],check=True,timeout=60)
        end = {"end":True,"second":True,"reference":audio(folder,"אַ",135),
               "nameReference":audio(folder,"אָלֶף",135)}
        failed = 0
        for heard, expected in CASES:
            # Include the wait before the child speaks and the endpoint pause.
            pcm = bytes(32000) + base64.b64decode(audio(folder,heard,155)) + bytes(20480)
            request = json.dumps({"pcm":base64.b64encode(pcm).decode()}) + "\n" + json.dumps(end) + "\n"
            result = subprocess.run([".local-reading/bin/python","-u","tools/worker.py","--letter"],
                                    text=True,input=request,capture_output=True,timeout=45,check=True)
            line = result.stdout.strip().splitlines()[-1]
            fields = json.loads(line)
            if not {"final","voice","second"} <= fields.keys():
                raise RuntimeError("Incomplete evaluation. Verify both offline recognizers.")
            verdict = subprocess.run([binary],text=True,input=line+"\n",capture_output=True,
                                     timeout=5,check=True).stdout.strip()
            correct = (verdict == "pass") == expected
            print("OK" if correct else "FAIL",heard or "silence",verdict,line,flush=True)
            failed += int(not correct)
        print(f"{len(CASES)-failed}/{len(CASES)} matched expectations")
        raise SystemExit(int(failed > 0))

if __name__ == "__main__":
    main()
