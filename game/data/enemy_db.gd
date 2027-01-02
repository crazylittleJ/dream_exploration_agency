class_name EnemyDB
## 敵人數值。resist 是抗性（0～1），armor 是護甲等級。數字越大越耐打。
const D := preload("res://scripts/combat/damage.gd")
const ALL := {
	"dweller": {"name": "影子居民", "model": "Dweller", "hp": 62.0, "speed": 2.9, "radius": 0.45, "height": 1.4, "scale": 1.05, "attack": "e_claw", "reach": 1.5, "wind": 0.46, "rest": 1.0,
		"stats": {"armor": {"physical": 2, "mage": 1}, "resist": {D.MELEE: 0.1, D.RANGE: 0.2, D.FROST: 0.25, D.NATURE: 0.15, D.DARK: 0.6}}},
	"snuffer": {"name": "熄燈人", "model": "Snuffer", "hp": 95.0, "speed": 3.1, "radius": 0.45, "height": 1.9, "scale": 1.0, "attack": "e_jab", "reach": 2.1, "wind": 0.42, "rest": 1.2,
		"stats": {"armor": {"physical": 1, "mage": 3}, "resist": {D.MELEE: 0.3, D.FLAME: 0.25, D.FROST: 0.25, D.NATURE: 0.15, D.DARK: 0.5, D.HOLY: 0.1}}},
	"echo": {"name": "迴聲", "model": "Echo", "hp": 58.0, "speed": 3.0, "radius": 0.45, "height": 1.6, "scale": 1.05, "attack": "e_echo", "reach": 9.5, "keep": 6.5, "wind": 0.50, "rest": 1.9,
		"stats": {"armor": {"physical": 0, "mage": 3}, "resist": {D.RANGE: 0.4, D.FLAME: 0.25, D.FROST: 0.1, D.NATURE: 0.15, D.DARK: 0.3, D.HOLY: 0.1}}},
	# ---- 案件 002。brain 決定行為：rush 直線突刺、ambush 偽裝成行李、mask 替同伴上護盾、copy 模仿探員
	"faceless": {"name": "無面乘客", "model": "Faceless", "hp": 66.0, "speed": 3.1, "radius": 0.45, "height": 1.6, "scale": 1.05, "attack": "e_case", "reach": 1.7, "wind": 0.48, "rest": 1.0,
		"stats": {"armor": {"physical": 1, "mage": 2}, "resist": {D.MELEE: 0.15, D.RANGE: 0.1, D.FROST: 0.2, D.DARK: 0.5}}},
	"puncher": {"name": "剪票員", "model": "Puncher", "hp": 92.0, "speed": 3.0, "radius": 0.5, "height": 1.9, "scale": 1.05, "attack": "e_lunge", "reach": 5.8, "wind": 0.78, "rest": 2.0, "brain": "rush",
		"stats": {"armor": {"physical": 3, "mage": 1}, "resist": {D.MELEE: 0.2, D.RANGE: 0.25, D.NATURE: 0.1, D.DARK: 0.4}}},
	"mimic": {"name": "會咬人的皮箱", "model": "Mimic", "hp": 44.0, "speed": 4.6, "radius": 0.42, "height": 0.8, "scale": 1.0, "attack": "e_bite", "reach": 1.25, "wind": 0.30, "rest": 0.7, "brain": "ambush",
		"stats": {"armor": {"physical": 2, "mage": 0}, "resist": {D.FLAME: 0.0, D.FROST: 0.3, D.MELEE: 0.1, D.DARK: 0.4}}},
	"mask": {"name": "低語面具", "model": "Mask", "hp": 52.0, "speed": 3.2, "radius": 0.45, "height": 1.7, "scale": 1.0, "attack": "e_mask", "reach": 9.0, "keep": 6.5, "wind": 0.55, "rest": 2.2, "brain": "mask",
		"stats": {"armor": {"physical": 0, "mage": 2}, "resist": {D.DARK: 0.5, D.NATURE: 0.2}}},
	"copy_vanguard": {"name": "冒充的守夜", "model": "Vanguard", "hp": 110.0, "speed": 3.8, "radius": 0.42, "height": 1.65, "scale": 1.12, "attack": "d_slash", "reach": 1.9, "wind": 0.34, "rest": 0.9, "brain": "copy", "clips": ["Idle", "Run", "Swing"], "stats": {"armor": {"physical": 2, "mage": 1}}},
	"copy_ranger": {"name": "冒充的扳機", "model": "Ranger", "hp": 85.0, "speed": 3.9, "radius": 0.42, "height": 1.65, "scale": 1.12, "attack": "d_shot", "reach": 8.5, "keep": 5.0, "wind": 0.26, "rest": 0.8, "brain": "copy", "clips": ["Idle", "Run", "Shoot"], "stats": {"armor": {"physical": 1, "mage": 1}}},
	"copy_cryomancer": {"name": "冒充的白袍", "model": "Cryomancer", "hp": 85.0, "speed": 3.6, "radius": 0.42, "height": 1.65, "scale": 1.12, "attack": "d_ice", "reach": 8.5, "keep": 5.0, "wind": 0.34, "rest": 1.1, "brain": "copy", "clips": ["Idle", "Run", "Cast"], "stats": {"armor": {"physical": 0, "mage": 2}}},
	"copy_pyromancer": {"name": "冒充的餘燼", "model": "Pyromancer", "hp": 85.0, "speed": 3.6, "radius": 0.42, "height": 1.65, "scale": 1.12, "attack": "d_fire", "reach": 8.0, "keep": 5.0, "wind": 0.38, "rest": 1.3, "brain": "copy", "clips": ["Idle", "Run", "Cast"], "stats": {"armor": {"physical": 0, "mage": 2}}},
	"collector": {"name": "拾面者", "model": "Collector", "hp": 2100.0, "speed": 2.7, "radius": 0.95, "height": 3.4, "scale": 1.1, "boss": true, "hp_per_player": 0.55, "script": "res://scripts/actors/collector.gd",
		"stats": {"armor": {"physical": 4, "mage": 4}, "resist": {D.MELEE: 0.05, D.RANGE: 0.1, D.FLAME: 0.05, D.FROST: 0.15, D.NATURE: 0.1, D.DARK: 0.45}}},
	"keeper": {"name": "守燈人", "model": "Keeper", "hp": 2000.0, "speed": 2.2, "radius": 1.0, "height": 3.6, "scale": 1.15, "boss": true,
		"stats": {"armor": {"physical": 4, "mage": 4}, "resist": {D.MELEE: 0.05, D.RANGE: 0.1, D.FLAME: 0.1, D.FROST: 0.2, D.NATURE: 0.1, D.DARK: 0.5, D.HOLY: 0.0}}},
}
## 每多一名探員，敵人的血量與數量增加的比例
const HP_PER_PLAYER := 0.32
const COUNT_PER_PLAYER := 0.45
const BOSS_HP_PER_PLAYER := 0.75
