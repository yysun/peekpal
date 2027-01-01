# The alias and certificate are public. Only the code comparison authorizes the first flight.
extends RefCounted
const NAME := "peekpal-plane.local"
const PORT := 47631
const CERT_PORT := 47630

static func local_ip(ip: String) -> bool:
	return ip.is_valid_ip_address() and ip.count(".") == 3 and (ip == "127.0.0.1" or ip.begins_with("10.") or ip.begins_with("192.168.") or (ip.begins_with("172.") and int(ip.get_slice(".",1)) in range(16,32)))

static func code(pem: String, challenge: String) -> String:
	return (pem + challenge).sha256_text().left(12).to_upper()

# A shared Site returns the temporary project ID to every viewer. Only a
# paired phone can match its suffix to a saved computer. Display only:
# the ID grants no access, carries no stable name and changes on each reset.
static func site_feed(site: String, verifier: String, nonce: String) -> String:
	var scope := JSON.stringify(["peekpal-feed", site, nonce]).to_utf8_buffer()
	var tag := Crypto.new().hmac_digest(HashingContext.HASH_SHA256, verifier.to_utf8_buffer(), scope)
	return nonce + tag.hex_encode().left(12)

# A Mac from before sound accepts any path and simply serves mirror1. No new client commands.
const AUDIO_PATH := "/audio1"
# Ends like the older path, so that a Mac without the phone voice still sends the sound controls.
const VOICE_PATH := "/voice2" + AUDIO_PATH
# Older Macs still recognize the voice and audio suffixes.
const PROJECT_PATH := "/project1" + VOICE_PATH
const QUESTION_PATH := "/questions1" + PROJECT_PATH
const RELAY_PATH := "/relay1" + QUESTION_PATH
const SITES_PATH := "/sites1" + RELAY_PATH
# The phone sets its own levels and can request a live voice stream.
const LOCAL_PATH := "/local1" + SITES_PATH
const CHUNK := 16384
const VOICE_WAITING := 32768 # Voice in the socket. The rest of its buffer stays free for headlines.
const BUFFER := 256 * 1024
const MAX_VOICE := 8 * 1024 * 1024 # Almost three minutes.

# Both players verify the original Mac before sending a pairing token.
static func pinned(ip: String, pem: String, path: String) -> WebSocketPeer:
	if not local_ip(ip): return null
	var cert := X509Certificate.new()
	if cert.load_from_string(pem) != OK or cert.save_to_string() != pem: return null
	var peer := WebSocketPeer.new()
	peer.inbound_buffer_size = BUFFER
	if peer.connect_to_url("wss://%s:%d%s" % [ip,PORT,path],TLSOptions.client(cert,"peekpal.local")) != OK: return null
	return peer
