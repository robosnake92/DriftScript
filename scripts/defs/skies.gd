class_name Skies extends RefCounted

const SKIES := {
	"sky_morning": ["#9EC9E8", "#C9DDEB", "#F4DCC8", "#8FA77A"],
	"sky_noon": ["#7FB6E0", "#A9CDEA", "#DCEBF2", "#86A86E"],
	"sky_afternoon": ["#86AFD6", "#B5CCE3", "#EAD9C2", "#8CA36B"],
	"sky_overcast": ["#A6B4C2", "#BFC9D2", "#D6DADC", "#7D9172"],
	"sky_golden": ["#8EA6CF", "#E8C7A8", "#F6C98E", "#8A8F5C"],
	"sky_dusk": ["#5F6FA3", "#B48CA6", "#F0A982", "#5F6E55"],
	"sky_night": ["#2B3566", "#5A5A8C", "#C78A8A", "#3E4A44"],
}


static func has(id: String) -> bool:
	return SKIES.has(id)


static func colors(id: String) -> PackedColorArray:
	var out := PackedColorArray()
	for hex: String in SKIES[id]:
		out.append(Color(hex))
	return out
