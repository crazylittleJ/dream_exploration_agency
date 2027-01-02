class_name Damage
## 傷害公式（docs/COMBAT_SPEC.md）。純計算，不依賴場景。
##   最終傷害 = 基礎傷害 × (1 - 抗性) ÷ (1 + 0.06 × 護甲等級)
const MELEE := "MELEE_PHYSICAL"
const RANGE := "RANGE_PHYSICAL"
const FLAME := "MAGE_FLAME"
const FROST := "MAGE_FROST"
const NATURE := "MAGE_NATURE"   # 雷、風、木、蒸氣、毒都屬於自然
const DARK := "MAGE_DARK"
const HOLY := "MAGE_HOLY"
const TYPES: Array[String] = [MELEE, RANGE, FLAME, FROST, NATURE, DARK, HOLY]
const COLORS := {MELEE: Color("dfe8ff"), RANGE: Color("ffe06a"), FLAME: Color("ff8a3c"), FROST: Color("8fe3ff"), NATURE: Color("9dff8a"), DARK: Color("b58cff"), HOLY: Color("fff2b0")}
const LABELS := {MELEE: "近戰物理", RANGE: "遠程物理", FLAME: "火焰", FROST: "冰霜", NATURE: "自然", DARK: "暗影", HOLY: "神聖"}

static func is_physical(type: String) -> bool: return type == MELEE or type == RANGE

## stats = { "armor": {"physical": int, "mage": int}, "resist": {類型: 0..1} }。無效輸入回傳 NAN。
static func compute(base: float, type: String, stats: Dictionary) -> float:
	if type not in TYPES or not is_finite(base) or base < 0.0: return NAN
	var armor: int = stats.get("armor", {}).get("physical" if is_physical(type) else "mage", 0)
	var resist: float = stats.get("resist", {}).get(type, 0.0)
	if armor < 0 or not is_finite(resist) or resist < 0.0 or resist > 1.0: return NAN
	return base * (1.0 - resist) / (1.0 + 0.06 * armor)
