class_name AgentDB
## 四位 DreamLinker。設定文字見 docs/setting/CHARACTERS.md。
const ORDER: Array[String] = ["vanguard", "ranger", "cryomancer", "pyromancer"]
const ALL := {
	"vanguard": {"name": "守夜", "en": "Vanguard", "job": "退役軍人", "role": "近戰・守護", "model": "Vanguard", "hp": 150.0, "speed": 5.4, "color": Color("7fa6ff"),
		"skills": ["slash", "guard", "charge"], "stats": {"armor": {"physical": 6, "mage": 3}}, "desc": "站在最前面的人。舉盾替隊友擋下攻擊，再一口氣撞開敵陣。"},
	"ranger": {"name": "扳機", "en": "Ranger", "job": "軟體工程師", "role": "遠程・機動", "model": "Ranger", "hp": 105.0, "speed": 6.0, "color": Color("ffc14d"),
		"skills": ["shot", "pierce", "roll"], "stats": {"armor": {"physical": 2, "mage": 2}}, "desc": "火力穩定，腳步最快。翻滾後可以立刻再開一發貫穿射擊。"},
	"cryomancer": {"name": "白袍", "en": "Cryomancer", "job": "醫師", "role": "控場・治療", "model": "Cryomancer", "hp": 100.0, "speed": 5.6, "color": Color("8fe3ff"),
		"skills": ["icicle", "frostfield", "stabilize"], "stats": {"armor": {"physical": 1, "mage": 4}}, "desc": "讓敵人慢下來，讓隊友站起來。"},
	"pyromancer": {"name": "餘燼", "en": "Pyromancer", "job": "畫家", "role": "範圍・爆發", "model": "Pyromancer", "hp": 95.0, "speed": 5.6, "color": Color("ff9a5c"),
		"skills": ["fireball", "firewall", "detonate"], "stats": {"armor": {"physical": 1, "mage": 3}}, "desc": "用畫筆點燃夢境。火焰不分敵我，請提醒隊友讓開。"},
}
