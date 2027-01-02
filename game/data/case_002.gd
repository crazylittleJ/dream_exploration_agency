class_name Case002
## 案件 002「沒有終點的末班車」的內容：線索、段落、敵人波次、台詞。劇情文字見 docs/setting/CASE_002.md。
const BRIEF: Array = [
	["normal", "探員，新的委託人是一位退休的列車長。"],
	["normal", "委託人開了四十年的末班車，記得每一位常客。退休以後，每晚仍然在夢裡執勤。"],
	["worry", "最近，乘客卻一個一個……換成了同一張陌生的臉。"],
	["serious", "昨晚驗票的時候，連委託人映在車窗上的臉，也變成了那張臉。"],
	["smile", "準備好之後，請躺上同步艙。這次的工作是……檢票。"],
]
const RETURN_WIN: Array = [
	["smile", "歡迎回來，探員。您辛苦了。"],
	["normal", "委託人醒來之後，把四十年來的乘客，一位一位叫出了名字。"],
	["smile", "案件 001 的委託人也打了電話來。母親的笑容……整張都想起來了。"],
	["worry", "只是，那本名冊的最後一頁還是空白的，卻已經蓋上了今天的日期。"],
	["normal", "……黑貓從剛才開始，就一直盯著那一頁。"],
]
## 分辨乘客的線索。fake / real 是外觀：bag 行李、hat 帽子、scarf 圍巾（"red"）、stare 盯著人看
const CLUES := {
	"bag": {"note": "沒有帶行李", "fake": {"bag": false}, "real": {"bag": true}},
	"hat": {"note": "沒有戴帽子", "fake": {"hat": false}, "real": {"hat": true}},
	"scarf": {"note": "圍著紅圍巾", "fake": {"scarf": "red"}, "real": {"scarf": ""}},
	"stare": {"note": "一直盯著人看", "fake": {"stare": true}, "real": {"stare": false}},
}
const SAY := {
	"clue1": ["serious", "乘客名冊上有線索。冒充者……%s。"],
	"clue2": ["serious", "這一節的冒充者，%s，而且%s。兩項都符合才是，請看仔細。"],
	"how": ["normal", "真正的乘客，請按住互動鍵檢票。冒充者，請直接攻擊拆穿它。"],
	"real": ["smile", "沒錯。票根是暖的……這位是真正的乘客。"],
	"fake": ["surprised", "面具掉下來了！果然是影子。"],
	"bad_punch": ["worry", "糟了，那是冒充者！它藉著檢票的時候偷襲！"],
	"bad_hit": ["worry", "等等……那位是真正的乘客！記憶受到驚嚇了。"],
	"found": ["smile", "找到了！就是它，請趁現在！"],
}
## spawn 起點 · enter_z 開始線 · music 音樂 · passengers 乘客數 / fakes 冒充者數 / clues 線索數
## hold 要撐過的秒數 · beam 號誌橫樑間隔（由長到短）
const STAGES: Array = [
	{"id": "deck", "spawn": Vector3(0, 0, 7.0), "enter_z": 99.0, "music": "train", "name": "展望車", "goal": "分辨乘客的真偽", "passengers": 4, "fakes": 2, "clues": 1,
		"enter": [["normal", "同步完成。探員，這裡是末班車的最後一節車廂。"], ["worry", "乘客……每一位都長著同一張臉。裡面混進了冒充者。"]],
		"waves": [{"at": 9.0, "who": {"faceless": 2}}, {"at": 24.0, "who": {"faceless": 3}}],
		"done": [["smile", "這節車廂的乘客，都想起自己是誰了。請繼續往前。"]]},
	{"id": "dining", "spawn": Vector3(0, 0, -20.6), "enter_z": -19.3, "music": "train", "name": "餐車", "goal": "替餐車的乘客檢票", "passengers": 7, "fakes": 3, "clues": 2,
		"enter": [["normal", "前面是餐車。委託人說，大家總是坐在固定的位子。"], ["worry", "有些行李箱……好像在動。請不要靠得太近。"]],
		"waves": [{"at": 10.0, "who": {"faceless": 2}}, {"at": 26.0, "who": {"faceless": 2, "mask": 1}}, {"at": 44.0, "who": {"faceless": 3, "puncher": 1}}, {"at": 64.0, "who": {"faceless": 3, "mask": 1, "puncher": 1}}],
		"cases": 4,
		"done": [["surprised", "我比對過了。那張臉……是案件 001 委託人的母親。"], ["serious", "有人把偷來的臉，戴在影子上。這班車，就是用來運送那些臉的。"]]},
	{"id": "freight", "spawn": Vector3(0, 0, -53.6), "enter_z": -52.4, "music": "train", "name": "貨車", "goal": "撐到列車通過號誌區", "hold": 62.0, "beam": [7.5, 4.6],
		"enter": [["serious", "貨車沒有車頂。前面有號誌橫樑，請站到沒有紅光的地方！"], ["normal", "來不及的話，看準時機跳過去也可以。橫樑也會打到影子。"]],
		"waves": [{"at": 4.0, "who": {"faceless": 3}}, {"at": 15.0, "who": {"puncher": 2, "faceless": 1}}, {"at": 28.0, "who": {"faceless": 3, "mask": 1}}, {"at": 42.0, "who": {"puncher": 2, "faceless": 3}}, {"at": 54.0, "who": {"faceless": 3, "mask": 1}}],
		"done": [["worry", "列車慢下來了。可是……路線圖上，這裡沒有車站。"]]},
	{"id": "table", "spawn": Vector3(0, 0, -103.0), "enter_z": -102.2, "music": "collector", "name": "轉車台", "goal": "面對車掌", "fight": "擊敗拾面者",
		"enter": [["serious", "前面那個人影穿著車掌制服。可是委託人說，這班車從來只有自己一位車掌。"]],
		"phase2": [["surprised", "它變成您們的樣子了！……它學得會臉，卻學不會名字。請找名牌寫錯的那一個！"]],
		"phase3": [["serious", "它開始著急了。面具快要撐不住了！"]],
		"done": [["surprised", "面具底下……什麼都沒有。這只是那個人留在夢裡的投影。"], ["serious", "它掉了一本乘客名冊。每一位被偷走臉的人……都在上面。"]]},
]
