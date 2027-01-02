class_name Cases
## 所有案件的登錄表，以及每個案件共用的台詞。新增案件的步驟見 docs/ADDING_A_CASE.md。
##   data 台詞與波次 · mission 流程程式 · crime 夢境犯罪類型 · stat 結案報告裡這個案件專屬的統計
const ORDER: Array[String] = ["001", "002"]
const ALL := {
	"001": {"title": "不再亮起的街燈", "crime": "記憶竊取", "blurb": "委託人夢見的小鎮，街燈一盞一盞熄滅。", "data": preload("res://data/case_001.gd"), "mission": "res://scripts/world/case_001_mission.gd", "stat": ["lamps", "點燈"]},
	"002": {"title": "沒有終點的末班車", "crime": "身分偽造", "blurb": "退休列車長的乘客，一個個換成同一張臉。", "data": preload("res://data/case_002.gd"), "mission": "res://scripts/world/case_002_mission.gd", "stat": ["tickets", "檢票"]},
}
const RETURN_FAIL: Array = [["worry", "您的意識已經平安回來了……太好了。"], ["normal", "夢境還在那裡。等您休息好，我們再試一次。"]]
const NEXT: Array = [["normal", "下一件委託，我已經放到任務板上了。準備好之後，請再告訴我。"]]
const RETRY: Array = [["serious", "我把連結調得更穩定了。這次承受的衝擊應該會小一些，請再試一次。"]]
const DOWNED: Array = [["worry", "有探員的同步率過低！請先去幫忙，任務可以等。"]]
const SOLO_SAVE: Array = [["worry", "請撐住！我來替您重新同步……這個方法只能用一次。"]]
static func lines(code: String) -> Dictionary: return (ALL[code].data as GDScript).get_script_constant_map()
static func name_of(code: String) -> String: return "案件 %s　%s" % [code, ALL[code].title]
