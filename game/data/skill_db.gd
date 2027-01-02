class_name SkillDB
## 技能表。想調整手感就改這裡。
##   cd 冷卻秒數 · cost 夢境能量 · dmg 基礎傷害 · wind 出手前搖秒數 · glyph 圖示用的字
##   shape：bolt 投射物 / cone 扇形 / nova 以自己為中心 / zone 地面區域 / wall 火牆 / dash 衝刺
##          beam 光束 / chain 連鎖 / meteor 延遲落下 / shield 舉盾 / detonate 引爆燃燒
const D := preload("res://scripts/combat/damage.gd")
const ALL := {
	# ---- 普通攻擊（不耗能量）
	"slash": {"name": "斬擊", "glyph": "斬", "type": D.MELEE, "shape": "cone", "dmg": 25.0, "range": 2.7, "angle": 120.0, "knock": 2.5, "leech": 0.07, "cd": 0.46, "cost": 0, "wind": 0.13, "anim": "Swing", "desc": "扇形橫斬，命中時回復少量穩定度。"},
	"shot": {"name": "連射", "glyph": "彈", "type": D.RANGE, "shape": "bolt", "dmg": 9.0, "speed": 27.0, "range": 15.0, "radius": 0.16, "spread": 2.5, "cd": 0.17, "cost": 0, "wind": 0.03, "anim": "Shoot", "desc": "快速射出夢境鉚釘。"},
	"icicle": {"name": "冰錐", "glyph": "冰", "type": D.FROST, "shape": "bolt", "dmg": 18.0, "speed": 19.0, "range": 14.0, "radius": 0.24, "slow": 0.3, "slow_t": 1.2, "cd": 0.40, "cost": 0, "wind": 0.12, "anim": "Cast", "desc": "射出冰錐，命中後減速。"},
	"fireball": {"name": "火球", "glyph": "火", "type": D.FLAME, "shape": "bolt", "dmg": 20.0, "speed": 16.0, "range": 13.0, "radius": 0.30, "splash": 1.6, "burn": 5.0, "burn_t": 2.5, "cd": 0.52, "cost": 0, "wind": 0.14, "anim": "Cast", "desc": "命中後爆開，並點燃敵人。"},
	# ---- 探員的起始技能
	"guard": {"name": "舉盾", "glyph": "盾", "type": D.MELEE, "shape": "shield", "dur": 2.6, "cd": 8.0, "cost": 20, "wind": 0.0, "anim": "Guard", "desc": "擋下前方的投射物，並大幅減傷。"},
	"charge": {"name": "衝鋒", "glyph": "突", "type": D.MELEE, "shape": "dash", "dmg": 34.0, "range": 6.5, "width": 1.2, "knock": 8.0, "stun": 0.7, "cd": 7.0, "cost": 20, "wind": 0.0, "anim": "Dash", "desc": "向前猛衝，撞飛沿途敵人。"},
	"pierce": {"name": "貫穿射擊", "glyph": "貫", "type": D.RANGE, "shape": "bolt", "dmg": 52.0, "speed": 36.0, "range": 20.0, "radius": 0.45, "pierce": true, "knock": 3.0, "cd": 5.0, "cost": 24, "wind": 0.10, "anim": "Shoot", "desc": "蓄力一擊，貫穿整排敵人。"},
	"roll": {"name": "翻滾", "glyph": "閃", "type": D.RANGE, "shape": "dash", "dmg": 0.0, "range": 5.5, "width": 0.0, "invuln": 0.45, "reset": true, "cd": 4.5, "cost": 12, "wind": 0.0, "anim": "Dash", "desc": "翻滾期間無敵，並重新裝填貫穿射擊。"},
	"frostfield": {"name": "霜域", "glyph": "霜", "type": D.FROST, "shape": "zone", "dmg": 9.0, "radius": 3.2, "dur": 5.0, "slow": 0.5, "slow_t": 0.6, "range": 10.0, "cd": 9.0, "cost": 30, "wind": 0.20, "anim": "Raise", "desc": "地面結霜，範圍內的敵人大幅減速。"},
	"stabilize": {"name": "穩定劑", "glyph": "癒", "type": D.HOLY, "shape": "zone", "heal": 11.0, "radius": 3.2, "dur": 4.5, "range": 9.0, "cd": 12.0, "cost": 34, "wind": 0.20, "anim": "Raise", "desc": "治療範圍內的所有探員。"},
	"firewall": {"name": "火牆", "glyph": "牆", "type": D.FLAME, "shape": "wall", "dmg": 20.0, "length": 7.0, "width": 1.1, "dur": 5.0, "burn": 5.0, "burn_t": 2.0, "range": 9.0, "cd": 9.0, "cost": 30, "wind": 0.18, "anim": "Swing", "desc": "畫出一道火牆。小心，也會燒到隊友。"},
	"detonate": {"name": "引爆", "glyph": "爆", "type": D.FLAME, "shape": "detonate", "dmg": 52.0, "radius": 2.4, "range": 11.0, "cd": 6.0, "cost": 24, "wind": 0.18, "anim": "Raise", "desc": "讓附近燃燒中的敵人全部爆炸。"},
	# ---- 記憶碎片領悟的技能（三選一）
	"chain": {"name": "雷鏈", "glyph": "雷", "type": D.NATURE, "shape": "chain", "dmg": 30.0, "jumps": 5, "jump": 5.5, "range": 11.0, "stun": 0.25, "cd": 5.5, "cost": 22, "wind": 0.12, "anim": "Cast", "learn": true, "desc": "閃電在敵人之間跳躍。"},
	"gust": {"name": "烈風", "glyph": "風", "type": D.NATURE, "shape": "cone", "dmg": 16.0, "range": 6.0, "angle": 90.0, "knock": 11.0, "cd": 6.0, "cost": 16, "wind": 0.14, "anim": "Swing", "learn": true, "desc": "把前方的敵人吹飛。"},
	"thorns": {"name": "荊棘", "glyph": "棘", "type": D.NATURE, "shape": "zone", "dmg": 14.0, "radius": 2.9, "dur": 4.0, "root": 0.5, "range": 10.0, "cd": 10.0, "cost": 30, "wind": 0.20, "anim": "Raise", "learn": true, "desc": "藤蔓纏住範圍內的敵人。"},
	"steam": {"name": "蒸氣爆", "glyph": "蒸", "type": D.NATURE, "shape": "nova", "dmg": 38.0, "radius": 3.8, "knock": 6.0, "slow": 0.4, "slow_t": 2.0, "cd": 7.0, "cost": 24, "wind": 0.16, "anim": "Raise", "learn": true, "desc": "以自己為中心噴發高溫蒸氣。"},
	"miasma": {"name": "毒霧", "glyph": "毒", "type": D.NATURE, "shape": "zone", "dmg": 19.0, "radius": 3.3, "dur": 6.0, "range": 10.0, "cd": 9.0, "cost": 28, "wind": 0.18, "anim": "Cast", "learn": true, "desc": "留下一片持續傷害的毒霧。"},
	"lance": {"name": "影槍", "glyph": "影", "type": D.DARK, "shape": "bolt", "dmg": 46.0, "speed": 24.0, "range": 15.0, "radius": 0.45, "pierce": true, "leech": 0.35, "cd": 6.0, "cost": 24, "wind": 0.12, "anim": "Cast", "learn": true, "desc": "貫穿敵人，並吸取意識穩定度。"},
	"collapse": {"name": "坍縮", "glyph": "虛", "type": D.DARK, "shape": "zone", "dmg": 10.0, "radius": 4.6, "dur": 1.8, "pull": 7.0, "burst": 58.0, "range": 11.0, "cd": 13.0, "cost": 38, "wind": 0.22, "anim": "Raise", "learn": true, "desc": "把敵人吸到一點，然後爆開。"},
	"ray": {"name": "曙光", "glyph": "光", "type": D.HOLY, "shape": "beam", "dmg": 42.0, "heal": 24.0, "range": 13.0, "width": 0.9, "cd": 7.0, "cost": 26, "wind": 0.16, "anim": "Cast", "learn": true, "desc": "光束傷害敵人，同時治療隊友。"},
	"sanctuary": {"name": "聖域", "glyph": "聖", "type": D.HOLY, "shape": "zone", "dmg": 14.0, "heal": 7.0, "radius": 3.4, "dur": 6.0, "range": 8.0, "kindle": true, "cd": 14.0, "cost": 36, "wind": 0.22, "anim": "Raise", "learn": true, "desc": "治療隊友、灼傷影子，並替範圍內的街燈添光。"},
	"meteor": {"name": "隕火", "glyph": "隕", "type": D.FLAME, "shape": "meteor", "dmg": 82.0, "radius": 3.1, "delay": 1.0, "burn": 6.0, "burn_t": 3.0, "knock": 5.0, "range": 13.0, "cd": 11.0, "cost": 36, "wind": 0.20, "anim": "Raise", "learn": true, "desc": "一秒後落下燃燒的隕石。"},
	"frostnova": {"name": "冰環", "glyph": "凍", "type": D.FROST, "shape": "nova", "dmg": 26.0, "radius": 4.3, "root": 1.7, "cd": 10.0, "cost": 28, "wind": 0.14, "anim": "Raise", "learn": true, "desc": "凍住身邊所有敵人。"},
	"whirl": {"name": "旋刃", "glyph": "旋", "type": D.MELEE, "shape": "zone", "dmg": 48.0, "radius": 2.9, "dur": 1.6, "follow": true, "range": 0.0, "cd": 9.0, "cost": 26, "wind": 0.05, "anim": "Swing", "learn": true, "desc": "刀刃繞身飛旋，可以邊移動邊攻擊。"},
	"volley": {"name": "箭雨", "glyph": "雨", "type": D.RANGE, "shape": "zone", "dmg": 42.0, "radius": 3.0, "dur": 2.0, "range": 13.0, "cd": 9.0, "cost": 28, "wind": 0.16, "anim": "Raise", "learn": true, "desc": "大量鉚釘從天而降。"},
	# ---- 敵人的招式
	"e_claw": {"name": "抓擊", "type": D.MELEE, "shape": "cone", "dmg": 11.0, "range": 1.9, "angle": 110.0, "knock": 3.0, "wind": 0.0, "anim": ""},
	"e_jab": {"name": "戳擊", "type": D.MELEE, "shape": "cone", "dmg": 14.0, "range": 2.6, "angle": 50.0, "knock": 4.0, "wind": 0.0, "anim": ""},
	"e_echo": {"name": "迴聲", "type": D.DARK, "shape": "bolt", "dmg": 12.0, "speed": 8.5, "range": 16.0, "radius": 0.38, "wind": 0.0, "anim": ""},
	"b_sweep": {"name": "揮燈", "type": D.MELEE, "shape": "cone", "dmg": 24.0, "range": 5.4, "angle": 150.0, "knock": 10.0, "wind": 0.0, "anim": ""},
	"b_slam": {"name": "燈杖重擊", "type": D.DARK, "shape": "nova", "dmg": 30.0, "radius": 4.2, "knock": 9.0, "wind": 0.0, "anim": ""},
	"e_case": {"name": "皮箱揮擊", "type": D.MELEE, "shape": "cone", "dmg": 12.0, "range": 2.1, "angle": 110.0, "knock": 5.0, "wind": 0.0, "anim": ""},
	"e_lunge": {"name": "剪票突刺", "type": D.MELEE, "shape": "lunge", "dmg": 17.0, "range": 7.0, "width": 1.5, "knock": 7.0, "wind": 0.0, "anim": ""},
	"e_bite": {"name": "啃咬", "type": D.MELEE, "shape": "cone", "dmg": 9.0, "range": 1.6, "angle": 120.0, "knock": 2.0, "wind": 0.0, "anim": ""},
	"e_mask": {"name": "低語", "type": D.DARK, "shape": "bolt", "dmg": 9.0, "speed": 9.5, "range": 15.0, "radius": 0.32, "prop": "Train/flying_mask", "wind": 0.0, "anim": ""},
	"d_slash": {"name": "模仿的斬擊", "type": D.MELEE, "shape": "cone", "dmg": 12.0, "range": 2.4, "angle": 110.0, "knock": 3.0, "wind": 0.0, "anim": ""},
	"d_shot": {"name": "模仿的射擊", "type": D.RANGE, "shape": "bolt", "dmg": 9.0, "speed": 15.0, "range": 14.0, "radius": 0.2, "wind": 0.0, "anim": ""},
	"d_ice": {"name": "模仿的冰錐", "type": D.FROST, "shape": "bolt", "dmg": 10.0, "speed": 12.0, "range": 14.0, "radius": 0.24, "slow": 0.3, "slow_t": 1.0, "wind": 0.0, "anim": ""},
	"d_fire": {"name": "模仿的火球", "type": D.FLAME, "shape": "bolt", "dmg": 11.0, "speed": 10.5, "range": 13.0, "radius": 0.3, "splash": 1.3, "wind": 0.0, "anim": ""},
	"b_mask": {"name": "飛面", "type": D.DARK, "shape": "bolt", "dmg": 14.0, "speed": 10.0, "range": 20.0, "radius": 0.45, "prop": "Train/flying_mask", "wind": 0.0, "anim": ""},
	"b_lunge": {"name": "強制剪票", "type": D.MELEE, "shape": "lunge", "dmg": 26.0, "range": 12.0, "width": 2.4, "knock": 10.0, "wind": 0.0, "anim": ""},
	"b_stamp": {"name": "作廢章", "type": D.DARK, "shape": "stamp", "dmg": 26.0, "radius": 2.6, "delay": 1.15, "knock": 6.0, "wind": 0.0, "anim": ""},
	"b_burst": {"name": "千面", "type": D.DARK, "shape": "nova", "dmg": 32.0, "radius": 6.5, "knock": 11.0, "wind": 0.0, "anim": ""},
	"b_wave": {"name": "熄滅之風", "type": D.DARK, "shape": "bolt", "dmg": 15.0, "speed": 9.0, "range": 20.0, "radius": 0.5, "wind": 0.0, "anim": ""},
}
static func learnable() -> Array: return ALL.keys().filter(func(k): return ALL[k].get("learn", false))
static func color(id: String) -> Color: return Damage.COLORS[ALL[id].type]
