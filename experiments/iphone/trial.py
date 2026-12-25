"""Exercise real Godot endpoints on a disposable Codex-format log and Git repo. Python is test-only."""
import datetime, json, os, re, shutil, signal, subprocess as sp, tempfile, time, uuid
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

def wait_for(name, text, timeout=12, count=1):
    end = time.monotonic() + timeout
    while time.monotonic() < end:
        if (run / name).read_text().count(text) >= count:
            return
        time.sleep(.1)
    raise RuntimeError((run / name).read_text()[-1400:])

def main(home):
    check = sp.run(["godot","--headless","--path",str(run/"phone"),"--quit-after","150",
                    "--script",str(Path("test_unconfirmed.gd").resolve())],check=True,
                   capture_output=True,text=True,timeout=20)
    assert "Unconfirmed host refused" in check.stdout and "SCRIPT ERROR" not in check.stderr
    # A paired phone can keep probing a disposable host. Give the fixture its own Bonjour name and ports.
    alias = "peekpal-test-" + uuid.uuid4().hex[:10] + ".local"
    for project_name in ("mac","phone"):
        copy = home / project_name
        shutil.copytree(run/project_name,copy)
        link = copy/"common/iphone/link.gd"
        link.write_text(link.read_text().replace("peekpal-plane.local",alias)
                        .replace("47630","48630").replace("47631","48631"))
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
        args = ["godot","--resolution","960x540","--path",str(home/("mac" if role.startswith("mac") else "phone")),
                "--script",str(Path("test_viewer.gd").resolve()),"--","--project="+str(workspace)]
        if role == "other": args.insert(1,"--headless")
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
    wait_for("trial.log","watching 1")
    emit("task_started")
    emit("item_completed",item=dict(type="AgentMessage",id="pre",phase="commentary",content=[dict(type="output_text",text="Already on screen")]))
    wait_for("trial.log","floating headline")
    viewer = start("phone","viewer.log")
    press("retry","phone")
    wait_for("viewer.log","Discovery reset")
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
    wait_for("viewer.log","Headline verified Already on screen")
    press("off")
    wait_for("viewer.log","Flags [false, false, true]")
    press("labels")
    wait_for("viewer.log","Flags [false, true, true]")
    press("cue")
    wait_for("viewer.log","Flags [true, true, true]")
    press("quiet")
    wait_for("viewer.log","Flags [true, true, false]")
    emit("user_message",message="Private question hidden by cue")
    emit("item_completed",item=dict(type="AgentMessage",id="wing",phase="commentary",content=[dict(type="output_text",text="正在检查机翼")]))
    emit("item_completed",item=dict(type="AgentMessage",id="queue",phase="commentary",content=[dict(type="output_text",text="Queued update")]))
    wait_for("viewer.log","Headline verified Queued update",25)
    for name in ["viewer.log","trial.log"]:
        assert re.findall(r"Headline verified (.+)",(run/name).read_text()) == ["Already on screen","正在检查机翼","Queued update"]
    assert "Received user.words" not in (run/"viewer.log").read_text()
    press("on")
    wait_for("trial.log","After on")
    emit("user_message",message="Please check the aircraft")
    wait_for("viewer.log","Preview verified")
    press("cue")
    wait_for("trial.log","Drawn user.words")
    assert "Drawn turn.started" not in (run/"trial.log").read_text()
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
    press("story")
    wait_for("viewer.log","Verified four points",20)
    # Stop the viewer longer than heartbeat expiry. A second process must not take its place.
    viewer.send_signal(signal.SIGSTOP)
    try:
        wait_for("trial.log","iPhone disconnected",15)
        other = start("other","other.log")
        wait_for("other.log","Disconnected",25)
        other.terminate()
        assert "Compare " not in (run/"other.log").read_text()
        assert "Source " not in (run/"other.log").read_text()
    finally:
        viewer.send_signal(signal.SIGCONT)
    wait_for("trial.log","iPhone resumed",20)
    for _ in range(150):
        if (run/"viewer.log").read_text().count("Verified four points")==2: break
        time.sleep(.1)
    else: raise AssertionError("Story did not return on reconnect")
    emit("task_started")
    emit("item_completed",item=dict(type="AgentMessage",id="hidden",phase="commentary",content=[dict(type="output_text",text="Hidden while story is active")]))
    emit("turn_aborted")
    time.sleep(3)
    assert (run/"trial.log").read_text().count("Drawn turn.finished") == 2
    assert (run/"viewer.log").read_text().count("Received progress")==5
    clears = (run/"viewer.log").read_text().count("headline cleared")
    press("direct")
    wait_for("viewer.log","headline cleared",count=clears+1)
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
    fake = home/"fake_voice"
    fake.write_text("#!/bin/sh\nread -r line\nprintf '\\300\\135\\000\\000'\nexec /bin/dd if=/dev/zero bs=48000 count=5 2>/dev/null\n")
    fake.chmod(0o700)
    press("audio")
    wait_for("reopen.log","After audio")
    time.sleep(.3)
    press("mix","phone")
    wait_for("restart.log","Mix verified")
    # A second recent Codex account pauses that source in the reader. Other workspace activity continues.
    folder2 = home/"empty"/"projects"/re.sub("[^a-zA-Z0-9]","-",str(project))
    folder2.mkdir(parents=True,exist_ok=True)
    fixture = folder2/"plane.jsonl"
    def write_row(role,content,**extra):
        with fixture.open("a") as f:
            print(json.dumps(dict(type=role,uuid=str(uuid.uuid4()),cwd=str(project),
                timestamp=datetime.datetime.now(datetime.timezone.utc).isoformat(),
                message=dict(role=role,content=content,**extra))),file=f)
    write_row("user","Look at the engine")
    new_id = str(uuid.uuid4())
    (folder/("rollout-test-"+new_id+".jsonl")).write_text(chat.read_text().splitlines()[0].replace(identifier,new_id).replace('"account"','"different"')+"\n")
    wait_for("reopen.log","mixed 1")
    write_row("assistant",[dict(type="text",text="Checking the engine"),dict(type="tool_use",name="Read",id="read",input=dict(file_path="/private/aircraft.gd"))],id="engine",stop_reason="tool_use")
    wait_for("restart.log","Headline verified Checking the engine")
    wait_for("restart.log","Label verified")
    wait_for("restart.log","PCM verified")
    wait_for("reopen.log","iPhone playing voice")
    press("unmute")
    press("silent")
    time.sleep(.3)
    press("silence","phone")
    wait_for("restart.log","Silence verified")
    write_row("assistant",[dict(type="text",text="private final answer")],id="end",stop_reason="end_turn")
    wait_for("reopen.log","Drawn turn.finished")
    assert (run/"restart.log").read_text().count("Received progress")==1
    saved = [home/"phone.json",next((home/"skills").glob("iphone-*.json"))]
    records = [path.read_bytes() for path in saved]
    press("capture")
    wait_for("restart.log","Restored mix")
    press("open")
    for index,role in enumerate(["phone","mac"],2):
        seen = (run/"restart.log").read_text().count("Source watching")
        press("retry",role)
        wait_for("reopen.log","iPhone resumed",25,index)
        wait_for("restart.log","Source watching",25,seen+1)
        wait_for("restart.log","Restored mix",25,index)
        assert [path.read_bytes() for path in saved] == records
    assert "Compare " not in (run/"restart.log").read_text()
    press("silence","phone")
    wait_for("restart.log","Silence verified",count=2)
    press("late")
    time.sleep(.5)
    press("nospeech","phone")
    wait_for("restart.log","Late speech rejected")
    press("interrupt")
    wait_for("reopen.log","Filtered and clear cancellation verified")
    press("silent")
    assert (run/"reopen.log").read_text().count("iPhone playing voice")==1
    press("cancel")
    second = start("mac2","duplicate.log")
    wait_for("duplicate.log","Initial iPhone waiting")
    press("open")
    press("ok")
    wait_for("duplicate.log","Stale window stopped")
    press("retry","phone")
    wait_for("restart.log","Discovery reset",count=2)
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
    close(viewer,"phone")
    wait_for("paused.log","iPhone disconnected")
    press("retry")
    wait_for("paused.log","After retry iPhone waiting")
    viewer = start("phone","pinned.log")
    wait_for("paused.log","iPhone resumed",25,2)
    wait_for("pinned.log","Source watching")
    press("forget")
    wait_for("stale.log","Stale window stopped")
    press("open","mac2")
    press("ok","mac2")
    close(second,"mac2")
    wait_for("paused.log","After forget Pair iPhone")
    assert not list((home/"skills").glob("iphone-*.json"))
    press("open")
    wait_for("pinned.log","TLS handshake error",25)
    assert (run/"paused.log").read_text().splitlines().count("iPhone connected")==2
    press("retry","phone")
    wait_for("pinned.log","Discovery reset")
    press("forget","phone")
    wait_for("pinned.log","Compare ",25)
    press("ok","phone")
    time.sleep(.5)
    assert (run/"pinned.log").read_text().count("Source watching")==1
    press("ok")
    wait_for("pinned.log","Source watching",25,2)
    for name in ["paused.log","pinned.log","reopen.log","viewer.log"]:
        assert "SCRIPT ERROR" not in (run/name).read_text()
    # Only the Mac retains a record. Retrying must not bypass comparison.
    close(viewer,"phone")
    (home/"phone.json").unlink()
    wait_for("paused.log","iPhone disconnected",count=3)
    viewer = start("phone","missing.log")
    wait_for("missing.log","Disconnected",25)
    press("retry")
    press("retry","phone")
    wait_for("missing.log","Discovery reset")
    assert "Source " not in (run/"missing.log").read_text()
    press("forget")
    press("open")
    wait_for("missing.log","Compare ",25)
    press("ok")
    time.sleep(.5)
    assert "Source " not in (run/"missing.log").read_text()
    press("ok","phone")
    wait_for("missing.log","Source watching",25)
    close(viewer,"phone")
    link = home/"phone/common/iphone/link.gd"
    link.write_text(link.read_text().replace('AUDIO_PATH := "/audio1"', 'AUDIO_PATH := ""'))
    viewer = start("phone","legacy.log")
    wait_for("legacy.log","Source watching",25)
    wait_for("legacy.log","Flags ")
    press("legacy")
    wait_for("paused.log","Legacy display only")
    assert "SCRIPT ERROR" not in (run/"restart.log").read_text()
    close(mac)
    close(viewer,"phone")
    print("Two-sided confirmation, recovery, cold restarts, isolation, pause, revoke and host pin passed")

with tempfile.TemporaryDirectory() as folder:
    try:
        main(Path(folder).resolve())
    finally:
        for proc in children:
            if proc.poll() is None: proc.terminate()
            proc.wait()
