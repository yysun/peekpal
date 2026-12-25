"""Exercise real Godot endpoints on a disposable Codex-format log and Git repo. Python is test-only."""
import datetime, json, os, re, subprocess as sp, sys, tempfile, time, uuid
from pathlib import Path

os.chdir(Path(__file__).resolve().parent)
os.umask(0o077)
run = Path(".run").resolve()
device = "--phone" in sys.argv
children = []

def spawn(name, args, **kwargs):
    with (run / name).open("w") as log:
        proc = sp.Popen(args, stdout=log, stderr=sp.STDOUT, **kwargs)
    children.append(proc)
    return proc

def wait_for(name, text, timeout=12):
    end = time.monotonic() + timeout
    while time.monotonic() < end:
        if text in (run / name).read_text():
            return
        time.sleep(.1)
    raise RuntimeError((run / name).read_text()[-1400:])

def main(home):
    project = home / "trial"
    project.mkdir()
    def git(*args):
        sp.run(["git", "-c", "user.name=Trial", "-c", "user.email=test@localhost", *args], cwd=project, check=True)
    git("init", "-q")
    git("commit", "--allow-empty", "-qm", "start")
    folder = home / "sessions"
    folder.mkdir()
    identifier = str(uuid.uuid4())
    chat = folder / ("rollout-test-" + identifier + ".jsonl")
    chat.write_text(json.dumps(dict(type="session_meta",payload=dict(id=identifier,cwd=str(project),source="vscode",
        originator="Codex Desktop",thread_source="user",creator_user_id="user",creator_account_id="account"))) + "\n")
    def emit(kind, **values):
        with chat.open("a") as f:
            stamp = datetime.datetime.now(datetime.timezone.utc).isoformat()
            print(json.dumps(dict(type="event_msg",timestamp=stamp,payload=dict(type=kind,turn_id="private",**values))),file=f)
    ip = sp.check_output(["ipconfig","getifaddr","en0"],text=True).strip() if device else "127.0.0.1"
    ticket = run / "trial.json"
    def endpoint(path):
        return ["godot","--headless","--path",str(run / path),"--"]
    mac = spawn("trial.log",endpoint("mac")+[ip,str(ticket),str(project)],env=dict(os.environ,CODEX_HOME=str(home)))
    wait_for("trial.log","Source watching")
    if device:
        sp.run(["./pair.sh",str(ticket)],check=True)
    else:
        for field in ["token","cert"]:
            bad = json.loads(ticket.read_text())
            if field == "token":
                bad[field] = "wrong"
            else:
                other = spawn("other.log",endpoint("mac")+[ip,str(home/"other"),str(project)],env=dict(os.environ,CODEX_HOME=str(home)))
                wait_for("other.log","Listening")
                bad[field] = json.loads((home/"other").read_text())[field]
                other.terminate()
            (home/"bad").write_text(json.dumps(bad))
            rejected = spawn("bad.log",endpoint("phone")+[str(home/"bad")])
            wait_for("bad.log","Disconnected")
            rejected.terminate()
            assert "Paired" not in (run/"trial.log").read_text()
            assert "Source watching" not in (run/"bad.log").read_text()
        spawn("viewer.log",["godot","--resolution","960x540","--path",str(run/"phone"),"--"]+[str(ticket)])
    wait_for("trial.log","Paired",40)
    emit("task_started")
    emit("user_message",message="private")
    wait_for("trial.log","Drawn turn.started")
    emit("token_count",info=dict(total_token_usage=dict(total_tokens=1200),
        last_token_usage=dict(input_tokens=800,output_tokens=400,reasoning_output_tokens=200)))
    for code in [1,0]:
        emit("item_completed",item=dict(type="CommandExecution",id=str(code),exit_code=code,command="private"))
        time.sleep(1)
    emit("task_complete")
    wait_for("trial.log","Drawn turn.finished")
    (project/"test").write_text("sample")
    git("add","test")
    git("commit","-qm","private")
    wait_for("trial.log","Drawn git.changed")
    log = (run/"trial.log").read_text()
    print(log,flush=True)
    assert log.count("Drawn tool.finished") == 2 and "Drawn model.replied" in log
    assert "private" not in log and "ERROR:" not in log
    assert max(map(int,re.findall(r" (\d+) ms",log))) < 1000
    if device:
        time.sleep(64)
    mac.terminate()
    if not device:
        wait_for("viewer.log","Disconnected")
        assert "SCRIPT ERROR" not in (run/"viewer.log").read_text()

try:
    with tempfile.TemporaryDirectory() as folder:
        main(Path(folder).resolve())
finally:
    for proc in children:
        if proc.poll() is None: proc.terminate()
        proc.wait()
