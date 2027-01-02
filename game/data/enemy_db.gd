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
	"keeper": {"name": "守燈人", "model": "Keeper", "hp": 2000.0, "speed": 2.2, "radius": 1.0, "height": 3.6, "scale": 1.15, "boss": true,
		"stats": {"armor": {"physical": 4, "mage": 4}, "resist": {D.MELEE: 0.05, D.RANGE: 0.1, D.FLAME: 0.1, D.FROST: 0.2, D.NATURE: 0.1, D.DARK: 0.5, D.HOLY: 0.0}}},
}
## 每多一名探員，敵人的血量與數量增加的比例
const HP_PER_PLAYER := 0.32
const COUNT_PER_PLAYER := 0.45
const BOSS_HP_PER_PLAYER := 0.75
