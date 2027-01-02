class_name Case001
## 案件 001「不再亮起的街燈」的內容：段落、敵人波次、台詞。劇情文字見 docs/setting/CASE_001.md。
const BRIEF: Array = [
	["normal", "探員，辛苦了。這次的委託人是一位上班族。"],
	["normal", "最近七天，委託人每晚都夢見童年居住的小鎮。每過一天，街燈就少亮一盞，居民也跟著消失。"],
	["worry", "今天早上……委託人發現，自己想不起母親的長相了。"],
	["serious", "這不像普通的噩夢。委託人已經同意連結，請幫忙找回缺失的記憶。"],
	["smile", "準備好之後，請躺上同步艙。我會一直在線上。"],
]
const RETURN_WIN: Array = [
	["smile", "歡迎回來，探員。您辛苦了。"],
	["normal", "委託人剛剛醒了。醒來的第一句話是……「我媽媽笑起來，眼睛會瞇成一條線。」"],
	["serious", "不過，守燈人一直在保護那段記憶。那麼，真正想把它拿走的人……是誰呢？"],
]
## spawn = 這一段的起點；enter_z = 走過這條線就開始；music = assets/audio/bgm_名稱.ogg
## hold = 守燈所需秒數；need = 最多需要幾盞（單人 2 盞、兩人以上 3 盞）
## 波次：at = 本段開始後幾秒；who = {敵人: 數量}（單人基準，人數越多越多）
const STAGES: Array = [
	{"id": "station", "spawn": Vector3(0, 0, 7.5), "enter_z": 99.0, "music": "town", "name": "車站前", "goal": "點亮車站前的街燈", "fight": "擊退影子居民",
		"enter": [["normal", "同步完成。探員，聽得到我的聲音嗎？"], ["normal", "那盞街燈還有餘溫。請靠近它，按住互動鍵把燈點亮。"]],
		"lit": [["surprised", "燈亮了……影子好像不敢靠近光。請記住這一點。"]],
		"waves": [{"at": 1.5, "who": {"dweller": 3}}, {"at": 13.0, "who": {"dweller": 4}}, {"at": 27.0, "who": {"dweller": 5}}],
		"done": [["smile", "附近安靜下來了。這塊碎片……裡面有一種新的感覺，請收下。"]]},
	{"id": "street", "spawn": Vector3(0, 0, -16.0), "enter_z": -14.6, "music": "town", "name": "商店街", "goal": "點亮商店街的街燈", "fight": "守住街燈，直到記憶穩定", "hold": 75.0, "need": 3,
		"enter": [["worry", "商店街……招牌都還在，卻一個人也沒有。"], ["serious", "讓街燈一起亮著，這裡的記憶就會慢慢穩定下來。燈越多越快。"]],
		"lit": [["serious", "有拿著長桿的影子！牠們不會理您，只想把燈熄掉。請優先攔下來。"]],
		"waves": [{"at": 3.0, "who": {"dweller": 3}}, {"at": 12.0, "who": {"snuffer": 1, "dweller": 2}}, {"at": 26.0, "who": {"snuffer": 2, "dweller": 2}}, {"at": 42.0, "who": {"dweller": 5, "snuffer": 1}}, {"at": 58.0, "who": {"snuffer": 2, "dweller": 4}}, {"at": 76.0, "who": {"snuffer": 2, "dweller": 4}}, {"at": 96.0, "who": {"snuffer": 2, "dweller": 5}}],
		"done": [["smile", "穩定下來了。您聽，遠遠的……好像有人在打招呼。"]]},
	{"id": "river", "spawn": Vector3(0, 0, -57.0), "enter_z": -56.0, "music": "town", "name": "河堤與老家", "goal": "點亮河堤兩側的街燈，打開老家的大門", "fight": "擊退聚集的影子",
		"enter": [["normal", "過了橋就是委託人的老家。大門和河堤兩端的街燈連在一起。"], ["worry", "喇叭的聲音怪怪的……請小心那些會發出回音的影子。"]],
		"lit": [["normal", "大門開了。請進去看看。"]],
		"waves": [{"at": 2.0, "who": {"echo": 2, "dweller": 2}}, {"at": 16.0, "who": {"echo": 2, "dweller": 3}}, {"at": 32.0, "who": {"echo": 2, "snuffer": 1, "dweller": 3}}, {"at": 52.0, "who": {"echo": 3, "snuffer": 1, "dweller": 3}}],
		"yard": {"echo": 2, "dweller": 5}, "photo": [["surprised", "這張照片……只有母親的臉不見了。"], ["worry", "線索都指向鐘樓。那裡有很大的東西在等著。請先做好準備。"]],
		"done": []},
	{"id": "tower", "spawn": Vector3(0, 3.0, -103.5), "enter_z": -104.5, "music": "boss", "name": "鐘樓廣場", "goal": "面對守燈人", "fight": "擊敗守燈人",
		"enter": [["serious", "鐘停在傍晚五點。就是這裡……探員，請小心！"]],
		"phase2": [["worry", "燈全部熄滅了！請邊移動邊把燈重新點亮，光可以削弱它。"]],
		"phase3": [["surprised", "請等一下。它為什麼……不追過來了？"]],
		"done": [["surprised", "原來如此。它不是在破壞記憶……它一直在保護這裡。"], ["smile", "燈亮了。探員，請帶著這份光回來吧。"]]},
]
