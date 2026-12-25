"""Exercise real Godot endpoints on a disposable Codex-format log and Git repo. Python is test-only."""
import datetime, json, os, re, signal, subprocess as sp, tempfile, time, uuid
from pathlib import Path

os.chdir(Path(__file__).resolve().parent)
os.umask(0o077)
run = Path(".run").resolve()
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
    check = sp.run(["godot","--headless","--path",str(run/"phone"),"--quit-after","150",
                    "--script",str(Path("test_unconfirmed.gd").resolve())],check=True,
                   capture_output=True,text=True,timeout=20)
    assert "Unconfirmed host refused" in check.stdout and "SCRIPT ERROR" not in check.stderr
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
    viewer = spawn("viewer.log",["godot","--resolution","960x540","--path",str(run/"phone"),"--script",str(Path("test_viewer.gd").resolve()),"--",str(run/"trial.log")])
    wait_for("viewer.log","Disconnected",25)
    env = dict(os.environ,CODEX_HOME=str(home))
    mac = spawn("trial.log",["./host.sh",str(project)],env=env)
    wait_for("trial.log","Source watching")
    wait_for("viewer.log","Compare ",25)
    def code():
        return re.findall(r"Compare ([A-F0-9]{12})",(run/"viewer.log").read_text())[-1]
    def approve(value):
        sp.run(["./pair.sh"],input=value+"\n",text=True,check=True)
    original = code()
    approve("0"*12 if original != "0"*12 else "F"*12)
    wait_for("trial.log","Code rejected")
    end = time.monotonic()+20
    while code() == original and time.monotonic()<end:
        time.sleep(.1)
    assert code() != original and "Source " not in (run/"viewer.log").read_text()
    approve(code())
    wait_for("trial.log","Paired")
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
    # Stop the viewer longer than heartbeat expiry. A second process must not take its place.
    viewer.send_signal(signal.SIGSTOP)
    try:
        wait_for("trial.log","Disconnected",15)
        other = spawn("other.log",["godot","--headless","--path",str(run/"phone")])
        wait_for("other.log","Disconnected")
        other.terminate()
        assert "Compare " not in (run/"other.log").read_text()
        assert "Source " not in (run/"other.log").read_text()
    finally:
        viewer.send_signal(signal.SIGCONT)
    wait_for("trial.log","Resumed",20)
    emit("task_started")
    emit("turn_aborted")
    time.sleep(3)
    assert (run/"trial.log").read_text().count("Drawn turn.finished") == 2
    mac.terminate()
    mac.wait(timeout=8)
    # Same address, different host key. No automatic fallback to pairing.
    replacement = spawn("replacement.log",["./host.sh",str(project)],env=env)
    wait_for("replacement.log","Listening")
    wait_for("viewer.log","TLS handshake error",20)
    assert "Paired" not in (run/"replacement.log").read_text()
    assert "SCRIPT ERROR" not in (run/"viewer.log").read_text()
    print("Rejection, recovery and host pin passed")

try:
    with tempfile.TemporaryDirectory() as folder:
        main(Path(folder).resolve())
finally:
    for proc in children:
        if proc.poll() is None: proc.terminate()
        proc.wait()
