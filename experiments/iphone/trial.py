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
    def start(role, log, workspace=project):
        env = dict(os.environ,CODEX_HOME=str(home),CLAUDE_CONFIG_DIR=str(home/"empty"),
                   PEEKPAL_HOME=str(home),TRIAL_HOME=str(home),TRIAL_ROLE=role)
        args = ["godot","--resolution","960x540","--path",str(run/("mac" if role.startswith("mac") else "phone")),
                "--script",str(Path("test_viewer.gd").resolve()),"--","--project="+str(workspace)]
        return spawn(log,args,env=env)
    def press(cmd,role="mac"):
        path = home/(role+".cmd")
        tmp = path.with_suffix(".tmp")
        tmp.write_text(cmd)
        tmp.replace(path)
        for _ in range(100):
            if not path.exists(): return
            time.sleep(.05)
        raise RuntimeError(cmd)
    def compare(count):
        for _ in range(250):
            codes = [re.findall(r"Compare ([A-F0-9]{12})",(run/name).read_text()) for name in ("viewer.log","trial.log")]
            if all(len(values)>=count for values in codes):
                assert codes[0][-1]==codes[1][-1]
                return codes[0][-1]
            time.sleep(.1)
        raise RuntimeError("Comparison timed out")
    mac = start("mac","trial.log")
    wait_for("trial.log","Initial Pair iPhone")
    viewer = start("phone","viewer.log")
    press("open")
    original = compare(1)
    press("ok","phone")
    time.sleep(.5)
    assert "Source " not in (run/"viewer.log").read_text()
    press("cancel")
    wait_for("viewer.log","Disconnected")
    press("open")
    assert compare(2) != original
    press("ok")
    time.sleep(.5)
    assert "Source " not in (run/"viewer.log").read_text()
    press("ok","phone")
    wait_for("viewer.log","Source watching")
    wait_for("viewer.log","Flags [true, false, true]")
    press("off")
    wait_for("viewer.log","Flags [false, false, true]")
    press("labels")
    wait_for("viewer.log","Flags [false, true, true]")
    press("cue")
    wait_for("viewer.log","Flags [true, true, true]")
    press("quiet")
    wait_for("viewer.log","Flags [true, true, false]")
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
        wait_for("trial.log","iPhone disconnected",15)
        other = start("other","other.log")
        wait_for("other.log","Disconnected")
        other.terminate()
        assert "Compare " not in (run/"other.log").read_text()
        assert "Source " not in (run/"other.log").read_text()
    finally:
        viewer.send_signal(signal.SIGCONT)
    wait_for("trial.log","iPhone resumed",20)
    emit("task_started")
    emit("turn_aborted")
    time.sleep(3)
    assert (run/"trial.log").read_text().count("Drawn turn.finished") == 2
    def close(proc,role="mac"):
        press("quit",role)
        proc.wait(timeout=8)
    close(mac)
    close(viewer,"phone")
    another = start("mac","another.log",home)
    wait_for("another.log","Initial Pair iPhone")
    close(another)
    mac = start("mac","reopen.log")
    viewer = start("phone","restart.log")
    wait_for("reopen.log","iPhone resumed",25)
    wait_for("restart.log","Source watching")
    wait_for("restart.log","Flags [true, true, false]")
    second = start("mac2","duplicate.log")
    wait_for("duplicate.log","Initial iPhone waiting")
    press("open")
    press("ok")
    wait_for("duplicate.log","Stale window stopped")
    close(second,"mac2")
    wait_for("reopen.log","After ok Resume iPhone")
    close(mac)
    mac = start("mac","paused.log")
    wait_for("paused.log","Initial Resume iPhone")
    press("open")
    press("ok")
    wait_for("paused.log","iPhone resumed",25)
    second = start("mac2","stale.log")
    wait_for("stale.log","Initial iPhone waiting")
    press("open")
    press("forget")
    wait_for("stale.log","Stale window stopped")
    press("open","mac2")
    press("ok","mac2")
    close(second,"mac2")
    wait_for("paused.log","After forget Pair iPhone")
    assert not list((home/"skills").glob("iphone-*.json"))
    press("open")
    wait_for("restart.log","TLS handshake error",25)
    assert (run/"paused.log").read_text().splitlines().count("iPhone connected")==1
    assert "SCRIPT ERROR" not in (run/"restart.log").read_text()
    close(mac)
    close(viewer,"phone")
    print("Two-sided confirmation, recovery, cold restarts, isolation, pause, revoke and host pin passed")

try:
    with tempfile.TemporaryDirectory() as folder:
        main(Path(folder).resolve())
finally:
    for proc in children:
        if proc.poll() is None: proc.terminate()
        proc.wait()
