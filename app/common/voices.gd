# The voice menu for each local engine. The first of each list is the default.
# The ids are the names inside the models. The server knows them from there.
const KOKORO_EN := ["af_heart", "af_alloy", "af_aoede", "af_bella", "af_jessica", "af_kore", "af_nicole", "af_nova", "af_river", "af_sarah", "af_sky",
	"am_adam", "am_echo", "am_eric", "am_fenrir", "am_liam", "am_michael", "am_onyx", "am_puck", "am_santa",
	"bf_alice", "bf_emma", "bf_isabella", "bf_lily", "bm_daniel", "bm_fable", "bm_george", "bm_lewis"]
# Kokoro's Mandarin voices have numbers only.
const WOMEN := "001 002 003 004 005 006 007 008 017 018 019 021 022 023 024 026 027 028 032 036 038 039 040 042 043 044 046 047 048 049 051 059 060 067 070 071 072 073 074 075 076 077 078 079 083 084 085 086 087 088 090 092 093 094 099"
const MEN := "009 010 011 012 013 014 015 016 020 025 029 030 031 033 034 035 037 041 045 050 052 053 054 055 056 057 058 061 062 063 064 065 066 068 069 080 081 082 089 091 095 096 097 098 100"
const KINDS := {"af":"US, female", "am":"US, male", "bf":"UK, female", "bm":"UK, male"}
# Each speaks both languages. The remark is from its makers.
const QWEN := {"ryan":"Ryan (male, dynamic)", "aiden":"Aiden (male, US)", "vivian":"Vivian (female, bright)", "serena":"Serena (female, gentle)",
	"uncle_fu":"Uncle Fu (male, mellow)", "dylan":"Dylan (male, Beijing)", "eric":"Eric (male, Sichuan)", "ono_anna":"Ono Anna (female, Japanese)", "sohee":"Sohee (female, Korean)"}

# Ids to names, in the order of the list. The key is that of the setting, such as "kokoro_en".
static func of(key: String) -> Dictionary:
	var found := {}
	match key:
		"cosyvoice_en": return {"english":"English"}
		"cosyvoice_zh": return {"shanghai":"Shanghainese (上海话)", "mandarin":"Mandarin"}
		"kokoro_en":
			for id in KOKORO_EN: found[id] = "%s (%s)" % [id.substr(3).capitalize(), KINDS[id.left(2)]]
		"kokoro_zh":
			for number in WOMEN.split(" "): found["zf_" + number] = "Female " + number
			for number in MEN.split(" "): found["zm_" + number] = "Male " + number
		"qwen_en": found = QWEN
		"qwen_zh":
			found["vivian"] = QWEN.vivian
			found.merge(QWEN)
	return found
