# 胖鴿吃城市 Fat Pigeon（試玩版）

整個遊戲只有一件事：**走過去就會吃掉，越吃越大，大到能把城市吃光。**

- 操作：只有移動（電腦 WASD／方向鍵，手機搖桿），沒有任何按鍵
- 吃的順序：麵包屑 → 薯條 → 披薩 → 垃圾桶 → 消防栓 → 長椅 → 樹 → 汽車 → 公車 → 大樓
- 比別人大 1.2 倍就能吃掉對方，被吃的人變回小鴿子從公園重生（6 秒保護）
- 被吃掉的東西過一陣子會長回來
- 數值全部在 `src/shared/Game.luau`

## 建置
本機 Git Bash：
```bash
cd ~/typhoon-game/fat-pigeon && rojo build default.project.json -o FatPigeon.rbxl
```
用 Roblox Studio 打開 `FatPigeon.rbxl`，按 Play。
