# The alias and certificate are public. Only the code comparison authorizes the first flight.
extends RefCounted
const NAME := "peekpal-plane.local"
const PORT := 47631
const CERT_PORT := 47630

static func local_ip(ip: String) -> bool:
	return ip.is_valid_ip_address() and ip.count(".") == 3 and (ip == "127.0.0.1" or ip.begins_with("10.") or ip.begins_with("192.168.") or (ip.begins_with("172.") and int(ip.get_slice(".",1)) in range(16,32)))

static func code(pem: String, challenge: String) -> String:
	return (pem + challenge).sha256_text().left(12).to_upper()

# An old Mac accepts this path and simply serves mirror1. No new client commands.
const AUDIO_PATH := "/audio1"
const MAX_CLIP := 1024 * 1024
const BUFFER := 2 * MAX_CLIP

static func valid_voice(bytes: PackedByteArray) -> bool:
	if bytes.size() < 6 or bytes.size() > MAX_CLIP or bytes.size() % 2 != 0: return false
	var rate := bytes.decode_u32(0)
	return rate >= 8000 and rate <= 48000
