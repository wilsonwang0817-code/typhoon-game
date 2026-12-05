# Pigeon Empire（鴿子帝國）

一款搞笑的 Roblox 多人鴿子遊戲。每個玩家都是一隻鴿子，在美式城市裡招募野鴿，帶回自己的屋頂鴿舍賺錢，也能偷別人的鴿子；PEST CONTROL 掃蕩時，全伺服器要合作打破鳥籠，把被抓走的鴿子救回來。

> 狀態：v0.3 原型。介面會依 Roblox 語言設定自動切換英文或繁體中文。

## 玩法循環

1. **招募**：城市各處都有野鴿，越高的屋頂越容易出現稀有鴿。普通鴿免費，其他要花金幣。
2. **帶回家**：鴿子抓在腳上（會飛得比較慢），飛回自己的鴿舍就會自動入住。
3. **賺錢**：鴿舍裡的鴿子每秒產金幣。人在鴿舍時直接入帳，不在時先存在招牌上，回家再一次領。
4. **升級**：翅膀速度、耐力、鴿舍空間、一次攜帶數量。
5. **偷鴿**：飛進別人沒上鎖的鴿舍，按 E 偷走一隻帶回家。被空投、車子或貓打中，鴿子就會掉下來（偷來的會飛回原主人家）。主人可以鎖上鴿舍 60 秒。
6. **掃蕩事件**：每隔幾分鐘，PEST CONTROL 會從每個鴿舍抓走一隻鴿子關進鳥籠。大家要在時間內啄鎖或空投把鎖打破：成功的話鴿子回家、出現 3 隻稀有鴿，參與的人每人 +300 金幣；失敗的話鴿子就被帶走了。

### 食物來源

食物給的金幣是「基本值 + 你鴿舍幾秒的收入」，所以越後期也還是值得撿。

| 食物 | 哪裡找 | 基本值 | 加上幾秒收入 |
|---|---|---|---|
| 麵包屑 | 公園、人行道；公園長椅旁的老奶奶會定時撒 | 5 | 2 |
| 薯條 | 按 E 撞倒人行道上的綠色垃圾桶（45 秒後恢復） | 12 | 4 |
| 披薩 | 隨機出現在高樓屋頂 | 30 | 10 |
| 熱狗 | 撞掉路人手上的熱狗；熱狗攤老闆偶爾也會掉一根 | 40 | 12 |
| 空投西裝族 | 每個西裝族 20 秒內只算一次 | 15 | 3 |

### 公平性（不儲值也玩得起來）

- **付費只買時間和外觀，不賣獨佔能力**：背包能多帶 1 隻，但升級也能做到；VIP 只加 50% 收入。
- **幸運加成全伺服器共享**：有人買幸運 x2，整個伺服器都受惠；掃蕩成功也會送全伺服器 3 分鐘免費幸運。
- **新手保護**：每秒收入低於 20 的鴿舍不能被偷；收入比小偷低 3 倍以上的鴿舍也不能偷，大戶沒辦法欺負新手。
- **免費獎勵**：每在線 10 分鐘可以領一次免費禮物（90 秒的收入，最少 150）；每日登入獎勵最多連續 7 天。
- **稀有鴿靠技術拿**：稀有鴿和披薩出現在高樓屋頂，靠飛行技術去搶，不能用錢買。

數值都在 `Config.luau` 裡（`Config.Food`、`Config.Protect*`、`Config.Gift*` 等），可以直接調整。

### 稀有度與收入

| 稀有度 | 品種 | 每秒收入 | 招募價 |
|---|---|---|---|
| 普通 | 街頭鴿、岩鴿 | 1 | 免費 |
| 少見 | 賽鴿、翻飛鴿 | 3 | 40 |
| 稀有 | 扇尾鴿、毛領鴿 | 9 | 250 |
| 史詩 | 球胸鴿、冠鳩 | 28 | 1,500 |
| 傳說 | 黃金鴿、皇家鴿 | 90 | 9,000 |
| 神話 | 宇宙鴿 | 320 | 60,000 |

變種會讓收入和價格翻倍：金色 ×2、霓虹 ×3、彩虹 ×5。

## 在 Roblox Studio 打開（Windows）

1. 安裝並登入 [Roblox Studio](https://create.roblox.com/)。
2. 下載本 repo 的 `build/PigeonEmpire.rbxl`（GitHub 網頁：點檔案 → Download raw file）。
3. 用 Roblox Studio 打開，按 **Play**（F5）。城市會在開始時自動生成。
4. 測試多人：在 **Test** 分頁選 **Clients and Servers**，玩家數選 2 以上，再按 **Start**。可以互相偷鴿、空投。
5. 想更快看到掃蕩：把 `ReplicatedStorage > Shared > Config` 裡的 `Config.Raid.FirstAt` 改成 20。

### 發布前要做的設定

- **伺服器人數**：Game Settings → Places → Max Players 設成 **8**（每人一座鴿舍，共 8 座）。
- **存檔**：發布後到 Game Settings → Security 打開 **Enable Studio Access to API Services**，Studio 裡才能測試存檔。
- **商店**：到 Creator Dashboard → 你的遊戲 → Monetization 建立以下項目，再把 ID 填進 `Config.Store`：
  - Developer Product：`luck`（全伺服器幸運 x2）、`coins`（金幣袋）
  - Game Pass：`vip`（VIP 鴿舍，收入 +50%）、`bag`（鴿子背包，多帶 1 隻）

  ID 還是 0 的項目，商店會顯示「即將推出」。
- **內容分級**：填寫 Experience Questionnaire。

### 把城市存進 Edit 模式（選用）

在 Studio 開 **View → Command Bar**，執行下面這行，再存檔：

```lua
require(game.ServerScriptService.Server.CityBuilder).build()
```

之後就能直接在 Edit 模式用 Creator Store 的素材替換大樓。

## 操作

| 動作 | 鍵盤 | 手機 | 手把 |
|---|---|---|---|
| 轉向／前進 | A D／W S（方向鍵也可以） | 左下搖桿 | 左搖桿 |
| 起飛、拍翅（按住連拍） | 空白鍵 | 拍翅 | A |
| 俯衝 | Shift | 俯衝 | L2 |
| 招募／偷／賣／撞垃圾桶／啄鎖 | E | 抓取 | X |
| 空投 | F | 空投 | R1 |
| 咕咕 | Q | 咕咕 | Y |

## 程式架構

用 [Rojo](https://rojo.space/) 管理，`default.project.json` 定義整個遊戲。

```
src/shared/   Config（數值、品種、升級、商店、雙語文字）、Layout（城市與鴿舍位置）、PigeonModel（三段翅膀鴿子模型）
src/server/   Main、CityBuilder、PlayerService（鴿舍、金幣、攜帶、偷鴿、升級、存檔）、WildService（野鴿）、
              RaidService（掃蕩）、Shop（Robux 商店）、WorldService（路人、計程車、貓、空投、麵包屑）、Net
src/client/   Main、Flight（飛行與鏡頭）、Interact（E 鍵互動提示）、HUD（自適應介面）、Visuals（翅膀動畫、名牌、特效）
prototypes/   早期網頁原型
```

### 自己重新打包（進階）

先安裝 [Rokit](https://github.com/rojo-rbx/rokit) 和 Rojo，然後在本機 Git Bash 執行：

```bash
cd /c/Users/<你的使用者名稱>/typhoon-game
rojo build default.project.json -o build/PigeonEmpire.rbxl
```
