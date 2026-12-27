# Only bare HTTPS origins may be opened on another device.
extends RefCounted

static func origin(value: String) -> String:
	var url := value.strip_edges().to_lower().trim_suffix("/")
	if url.contains("\n") or url.contains("\r") or url.length() > 270 or not url.begins_with("https://"): return ""
	var parts := url.substr(8).split(":")
	if parts.size() > 2: return ""
	var labels := parts[0].split(".")
	if labels.size() < 2 or parts[0].length() > 253: return ""
	var valid := RegEx.create_from_string("^[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?$")
	for label in labels:
		if valid.search(label) == null: return ""
	if parts.size() == 2:
		if not RegEx.create_from_string("^[0-9]{1,5}$").search(parts[1]) or int(parts[1]) < 1 or int(parts[1]) > 65535: return ""
		if int(parts[1]) == 443: url = "https://" + parts[0]
	if parts[0].ends_with(".chatgpt.site") and not sites(url): return ""
	return url

static func sites(url: String) -> bool:
	return RegEx.create_from_string("^https://[a-z0-9-]+[.][a-z0-9-]+[.]chatgpt[.]site$").search(url) != null
