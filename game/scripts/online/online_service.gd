class_name OnlineService
extends Node
## 線上服務的共同介面：房間、好友、邀請。
## 遊戲其他部分只認得這個介面，所以換平台時只要多寫一個子類別，例如 iOS 沒有 Steam，可以改接 Epic 線上服務。
## 子類別拿到 MultiplayerPeer 之後，交給 Net.host_with() 或 Net.join_with()，後面的連線流程完全相同。
signal changed                                   ## 可用狀態或自己的房間有變
signal rooms_changed                             ## 好友的房間清單有變
signal invited(who: String, room_id: int)        ## 收到邀請
var label := "線上"
var ready_ok := false
var reason := "這個版本沒有線上服務"
var room := 0                                    ## 自己所在的房間，0 = 沒有
var rooms := {}                                  ## 好友的房間 id → { host, members, version }

func start() -> void: pass                       ## 啟動或重試
func can_retry() -> bool: return false
func host() -> void: Net.failed.emit(reason)
func join(_room: int) -> void: Net.failed.emit(reason)
func leave() -> void: pass
func refresh_rooms() -> void: pass
func friends() -> Array: return []               ## [{ id, name, playing, room }]
func invite(_friend: int) -> bool: return false
func has_overlay() -> bool: return false         ## 平台自己的邀請視窗能不能用
func open_overlay() -> void: pass
