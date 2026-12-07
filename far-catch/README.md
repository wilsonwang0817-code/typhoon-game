# 遠距離抓動物 Far Catch（Snipe For Animals 式仿作，試玩版）

**玩法循環**：站上發光平台 → 對準走道上的動物發射網子 → 擲骰子決定幸運倍率 → 抽出動物（種類／尺寸／黃金・紅寶石・彩虹）→ 放到自己地盤每秒賺錢 → 站進地盤的訓練圈打假人提升射程 → 射程夠了開放更遠、更值錢的區域。

- 區域：農場 → 草原（750）→ 叢林（3K）→ 沙漠（15K）→ 雪地（60K）→ 海洋（250K）→ 恐龍谷（1M）
- 升級：訓練假人（射程／發）、網槍（骰子數、裝填速度）、地盤格數
- 背包 30 格，「放最好的」自動把最賺的放上地盤，「全部賣掉」換現金
- 電腦：左鍵射擊、按住右鍵（或 Q）瞄準鏡；手機：射擊鍵、瞄準鏡鍵
- 6 人伺服器、DataStore 存檔
- 數值全在 `src/shared/Data.luau`，文字在 `src/shared/Text.luau`

## 建置
本機 Git Bash：
```bash
cd ~/typhoon-game && git pull origin main && cd far-catch && rojo build default.project.json -o FarCatch.rbxl
```
