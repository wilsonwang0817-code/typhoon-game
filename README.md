# Pigeon Breakout（鴿子大劫獄）

一款搞笑的 Roblox 多人鴿子遊戲：每個玩家都是一隻鴿子，在美式城市裡生存、找食物、捉弄路人，進化出各種能力，最後闖進 PEST CONTROL 屋頂上的大鳥籠，把被抓走的鴿群救出來。

> 狀態：第一章原型（v0.1）。介面會依 Roblox 語言設定自動切換英文／繁體中文。

## 在 Roblox Studio 打開（Windows）

1. 安裝並登入 [Roblox Studio](https://create.roblox.com/)。
2. 下載本 repo 的 `build/PigeonBreakout.rbxl`（GitHub 網頁：點檔案 → Download raw file）。
3. 用 Roblox Studio 打開這個檔案。
4. 按上方的 **Play**（或 F5）試玩。城市會在開始時自動生成，大約需要幾秒。
5. 想測試多人：在 **Test** 分頁選 **Clients and Servers**，玩家數選 2，再按 **Start**。

### 把城市存進 Edit 模式（選用）

城市預設在遊戲開始時才生成。如果想在 Edit 模式就看到並手動修改城市：

1. 在 Studio 開啟 **View → Command Bar**。
2. 貼上下面這行並按 Enter：

```lua
require(game.ServerScriptService.Server.CityBuilder).build()
```

3. 存檔。之後伺服器發現 `Workspace.City` 已經存在，就不會再重新生成。

### 存檔功能

玩家等級、進化和任務進度會存在 DataStore。在 Studio 測試存檔前，需要先把遊戲發布，再到 **Game Settings → Security** 打開 **Enable Studio Access to API Services**。沒打開也能玩，只是不會存檔。

### 發布

**File → Publish to Roblox**，填入名稱和描述。發布前記得完成 Creator Dashboard 的內容分級問卷（Experience Questionnaire）。

## 操作

| 動作 | 鍵盤 | 手機 | 手把 |
|---|---|---|---|
| 轉向／前進 | A D／W S（方向鍵也可以） | 左下搖桿 | 左搖桿 |
| 起飛、拍翅（按住連拍） | 空白鍵 | 拍翅 | A |
| 俯衝 | Shift | 俯衝 | L2 |
| 高速時拉升 | S | 搖桿往下 | 左搖桿往下 |
| 空投 | E | 空投 | X |
| 咕咕 | Q | 咕咕 | Y |

## 第一章任務

1. 降落在任一棟大樓的屋頂
2. 吃掉 10 份麵包屑
3. 撞掉路人的熱狗，再把它吃掉
4. 在 3 個西裝上班族頭上空投
5. 找到被抓走的鴿群（PEST CONTROL 屋頂）

## 進化（升級時三選一）

| 路線 | 能力 | 效果 |
|---|---|---|
| 通用 | 強健翅膀 | 拍翅消耗的體力減少 35% |
| 戰鬥鴿 | 砲彈俯衝 | 高速俯衝會把人撞倒，俯衝速度 +20% |
| 小偷鴿 | 神偷之喙 | 吃東西範圍變大，食物效果 +50% |
| 小偷鴿 | 低調行事 | 貓咪發現你的距離減半 |
| 領袖鴿 | 超大坨 | 空投範圍變大，彈藥上限 +2 |
| 領袖鴿 | 咕咕號召 | 按 Q 召喚 3 隻野鴿跟著你飛（可選兩次） |

## 程式架構

用 [Rojo](https://rojo.space/) 管理，`default.project.json` 定義整個遊戲。

```
src/shared/   Config（數值、任務、進化、雙語文字）、Layout（城市版面）、PigeonModel（鴿子模型）
src/server/   Main、CityBuilder（城市生成）、PlayerService（玩家、任務、進化、存檔）、WorldService（食物、路人、計程車、貓、空投）、Net
src/client/   Main、Flight（飛行與鏡頭）、HUD（介面、搖桿）、Visuals（翅膀動畫、漂浮文字、羽毛）
prototypes/   早期網頁原型（three.js 鴿子、彈幕對戰）
```

設計重點：
- 每位玩家的鴿子由自己的電腦負責物理（network ownership），透過 AlignPosition／AlignOrientation 移動，所以飛行沒有延遲。
- 數值和任務由伺服器判定（吃東西會檢查距離、空投會檢查彈藥），存在玩家的 Attribute 上，客戶端只負責顯示。

### 自己重新打包（進階）

需要先安裝 [Rokit](https://github.com/rojo-rbx/rokit) 和 Rojo。在本機 Git Bash 執行：

```bash
cd /c/Users/<你的使用者名稱>/typhoon-game
rojo build default.project.json -o build/PigeonBreakout.rbxl
```

想一邊改程式一邊即時同步到 Studio，就改用 `rojo serve`，再從 Studio 的 Rojo 外掛按 Connect。
