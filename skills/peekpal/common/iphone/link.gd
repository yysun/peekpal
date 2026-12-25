# The alias and certificate are public. Only the code comparison authorizes the first flight.
extends RefCounted
const NAME := "peekpal-plane.local"
const PORT := 47631
const CERT_PORT := 47630

static func local_ip(ip: String) -> bool:
	return ip.is_valid_ip_address() and ip.count(".") == 3 and (ip == "127.0.0.1" or ip.begins_with("10.") or ip.begins_with("192.168.") or (ip.begins_with("172.") and int(ip.get_slice(".",1)) in range(16,32)))

static func code(pem: String, challenge: String) -> String:
	return (pem + challenge).sha256_text().left(12).to_upper()
