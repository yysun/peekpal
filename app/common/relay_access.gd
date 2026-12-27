# Only the origin and a random revision live in the private workspace preference.
# Bind the Keychain account to both, so editing a file cannot redirect a secret.
extends "res://common/choice.gd"
const Address := preload("res://common/relay_address.gd")
var record := ""
var origin := ""

func _init(reader: Node) -> void:
	super("relay",reader.project,reader.store_home,reader.uid)
	record = recall()
	origin = Address.origin(record.get_slice(" ",0))

func account(entry: String) -> String:
	return (path + "\n" + entry).sha256_text()

func keychain(action: String, entry: String, secret := "") -> String:
	if entry == "" or OS.get_name() != "macOS": return ""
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
	if record == "" or not FileAccess.file_exists(path): return false
	var f := FileAccess.open(path,FileAccess.READ)
	return f != null and f.get_length() <= 1024 and f.get_as_text() == JSON.stringify({"version":1,kind:record})

func read_key() -> String:
	return keychain("get",record) if origin != "" and current() else ""

# Keep the Sites writer separate from the service token shared with a phone.
# Scope both to this workspace. Rotating the service token on the same Site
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
	if keychain("store",next,secret) != "OK": return false
	if keychain("get",next) != secret or not remember(next):
		keychain("erase",next)
		return false
	if record != "":
		keychain("erase",record)
		if Address.sites(origin) and origin != url: keychain("erase","publisher " + origin)
	origin = url
	record = next
	return true

func forget() -> bool:
	if record == "": return true
	if not current() or not remember(""): return false
	var removed := keychain("erase",record) == "OK"
	if Address.sites(origin) and keychain("erase","publisher " + origin) != "OK": removed = false
	record = ""
	origin = ""
	return removed
