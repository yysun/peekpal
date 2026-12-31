# Only the origin and a random revision live in the private preference. One relay serves every project.
# Bind the OS credential to both, so editing a file cannot redirect a secret.
extends "res://common/choice.gd"
const WindowsSecret := preload("res://common/relay_windows.gd")
const Address := preload("res://common/relay_address.gd")
# Stopped is an explicit user choice. Keep the Keychain account stable.
# Older clients cannot read a credential under the suffixed name.
const STOPPED := " stopped"
const SavedFile := preload("res://common/saved_file.gd")
var home := ""
var record := ""
var origin := ""

func _init(reader, file := "") -> void:
	super("relay","",reader.store_home,reader.uid)
	home = reader.store_home
	path = file if file != "" else SavedFile.path("relay",home)
	record = recall()
	origin = Address.origin(record.get_slice(" ",0))

func account(entry: String) -> String:
	return (path + "\n" + entry).sha256_text()

# A Windows Settings request has two temporary, separately scoped values.
# Only the waiting viewer can consume a response before its own deadline.
func request_slot(project: String, site: String, code: String, reply := false) -> WindowsSecret:
	var entry := JSON.stringify(["request",project,site,code,reply])
	return WindowsSecret.new(path,account(entry))

func keychain(action: String, entry: String, secret := "") -> String:
	if entry == "": return ""
	if OS.get_name() == "Windows": return WindowsSecret.new(path,account(entry)).apply(action,secret)
	if OS.get_name() != "macOS": return ""
	var helper := """IFS= read -r secret || exit 1
helper=$(/usr/bin/env -u GIT_EXEC_PATH /usr/bin/git --exec-path)/git-credential-osxkeychain
{
 printf 'protocol=https\\nhost=peekpal-relay.invalid\\nusername=%s\\n' "$1"
 if [ "$2" = store ]; then printf 'password=%s\\n' "$secret"; fi
 printf '\\n'
} | /usr/bin/perl -e 'alarm 8; exec @ARGV' "$helper" "$2" && echo OK || echo FAILED"""
	var pipe := Shell.start("/bin/sh",["-c",helper,"peekpal",account(entry),action])
	if pipe.is_empty(): return ""
	var io: FileAccess = pipe.stdio
	io.store_string(secret + "\n")
	io.flush()
	var value := ""
	while io.get_error() == OK:
		var line := io.get_line()
		if line.begins_with("password="): value = line.substr(9)
		if line == "FAILED": break
		if line == "OK":
			io.close()
			return value if action == "get" else "OK"
	io.close()
	return ""

func current() -> bool:
	return record != "" and matches(record)

func matches(entry: String) -> bool:
	if not FileAccess.file_exists(path): return false
	var f := FileAccess.open(path,FileAccess.READ)
	return f != null and f.get_length() <= 1024 and f.get_as_text() == JSON.stringify({"version":1,kind:entry})

func stopped() -> bool:
	return record.ends_with(STOPPED)

func set_stopped(value: bool) -> bool:
	if not current(): return false
	if stopped() == value: return true
	var next := record.trim_suffix(STOPPED) + (STOPPED if value else "")
	if not remember(next): return false
	record = next
	return true

func read_key() -> String:
	return keychain("get",record.trim_suffix(STOPPED)) if origin != "" and current() else ""

# Keep the Sites writer separate from the service token shared with a phone.
# Scope both to this file. Rotating the service token on the same Site
# keeps its publishing key. Forgetting the Site removes both.
func writer(url: String) -> String:
	if not Address.sites(url) or origin != url or not current(): return ""
	var value := keychain("get","publisher " + url)
	return value if value.length() == 64 and value.is_valid_hex_number() else ""

static func suitable(url: String, secret: String) -> bool:
	if url == "" or Address.origin(url) != url: return false
	if Address.sites(url):
		return secret.length() >= 16 and secret.length() <= 2048 and RegEx.create_from_string("^[!-~]+$").search(secret) != null and not secret.contains("\n")
	return RegEx.create_from_string("^[a-f0-9]{64}$").search(secret) != null and secret.length() == 64

func persist(url: String, secret: String) -> bool:
	if not suitable(url,secret) or recall() != record: return false
	var next := url + " " + Crypto.new().generate_random_bytes(16).hex_encode()
	var entry := next + (STOPPED if stopped() else "")
	if keychain("store",next,secret) != "OK": return false
	# Keychain can block on a system prompt. Respect a concurrent Stop or switch.
	if keychain("get",next) != secret or recall() != record or not remember(entry):
		keychain("erase",next)
		return false
	if record != "":
		keychain("erase",record.trim_suffix(STOPPED))
		if Address.sites(origin) and origin != url: keychain("erase","publisher " + origin)
	origin = url
	record = entry
	return true

# A saved relay that fails the checks. Nothing can replace it before the owner looks at it.
func unreadable() -> bool:
	return record == "" and FileAccess.file_exists(path) and not SavedFile.blank(path,"relay")

# Older folders can have saved other relays, with their own keys. The one in use goes last.
func forget() -> bool:
	if record != "" and not current(): return false
	var removed := true
	for file in SavedFile.all("relay",home):
		if file == path: continue
		var older = get_script().new({"store_home":home,"uid":uid},file)
		removed = older.clear() and removed
		# Clearing the one in use now would put this one in its place.
		if older.recall() != "":
			set_stopped(true)
			return false
	return clear() and removed

func clear() -> bool:
	if record == "": return not unreadable()
	if not current() or not remember(""): return false
	var removed := keychain("erase",record.trim_suffix(STOPPED)) == "OK"
	if Address.sites(origin) and keychain("erase","publisher " + origin) != "OK": removed = false
	record = ""
	origin = ""
	return removed
