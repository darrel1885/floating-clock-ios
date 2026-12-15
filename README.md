# 懸浮時鐘（FloatingClock）iOS 原生 App

原生 iOS 懸浮數位時鐘，樣式與網頁版小窗一致：**10:1 細長條、黑底、青色圓點＋白色時分、較小的青色秒數**。
按下「開啟懸浮時鐘」後，時鐘會以子母畫面（PiP）浮在其他 App 上方，可拖曳移動、雙指捏合縮放。
主畫面可設定 24／12 小時制、是否顯示秒數、強調色（青、綠、粉紅、黃、紫、白）。

- Bundle ID：`com.darrel.floatingclock`
- 最低系統：iOS 16.0（你的 iOS 17.0.1 以上可裝）
- 安裝方式：未簽名 IPA ＋ iTools（愛思助手）以自己的 Apple ID 自簽
- **重要：免費 Apple ID 自簽的 App 只有 7 天有效期**，到期要接電腦重新簽名安裝（見下方「7 天後續簽」）

---

## 一、取得未簽名 IPA（GitHub Actions 雲端編譯，不用 Mac）

這個專案不需要 `.xcodeproj`，用 XcodeGen 從 `project.yml` 產生專案，
並附了 GitHub Actions 工作流程，在雲端 macOS 機器上編譯出未簽名 IPA。

1. 直接到本 repo 的 **Releases** 頁面，下載最新一版的 `FloatingClock-unsigned.ipa`
   （每次推送到 `main` 都會自動編譯並發布新 Release，不需要登入就能下載）。
2. 或到 **Actions** 分頁點進最新一次 **Build Unsigned IPA** 執行紀錄，
   在頁面下方 **Artifacts** 區下載 **FloatingClock-unsigned-ipa**，解壓後得到同一個 IPA。
3. App 圖示不在 repo 裡，由 CI 用 `scripts/generate_icon.py` 在編譯前自動產生。

> 本機（Linux）無法直接編譯 iOS App：Apple 的 Xcode 工具鏈只在 macOS 上執行，
> 所以 IPA 一律由上面的雲端流程產生，不要相信任何號稱能在 Windows／Linux 本機產出可安裝 IPA 的工具。

## 二、用 iTools 簽名安裝

準備：一台 Windows（或 Mac）電腦、傳輸線、iTools（愛思助手，請只從官方網站下載）。

1. 用傳輸線連接 iPhone 與電腦，手機跳出「信任這台電腦」時點**信任**並輸入密碼。
2. 開啟 iTools，確認已正確辨識你的 iPhone。
3. 進入**工具箱 → IPA 簽名**。
4. 點**添加 IPA 文件**，選擇剛下載的 `FloatingClock-unsigned.ipa`。
5. 點**添加 Apple ID**，輸入用來簽名的 Apple ID 與密碼
   （強烈建議另外註冊一個專門簽名的 Apple ID，不要用主帳號，理由見下方注意事項）。
   若帳號有雙重認證，依畫面提示輸入驗證碼。
6. 勾選**簽名後自動安裝**，按開始簽名，等待安裝完成。
7. 手機桌面出現「懸浮時鐘」圖示即安裝成功（先不要急著打開，還要完成下面兩步）。

## 三、信任證書與開啟開發者模式

1. **信任開發者證書**：手機「設定 → 一般 → VPN 與裝置管理」，
   在「開發者 APP」列表點你的 Apple ID，選擇**信任**。
2. **開啟開發者模式**（iOS 16 以上自簽 App 必須）：「設定 → 隱私權與安全性 → 開發者模式」開啟，
   依提示重新啟動手機，重開後確認開啟並輸入密碼。
   - 若設定裡找不到「開發者模式」，先用傳輸線連接電腦並在 iTools 中辨識一次裝置，或安裝任一自簽 App 後再回來看。
3. **開啟子母畫面自動啟動**：「設定 → 一般 → 子母畫面」，開啟「自動啟動子母畫面」。
4. 打開「懸浮時鐘」，按**開啟懸浮時鐘**，看到 10:1 細長條浮出後，
   回到主畫面或切換到其他 App，時鐘會浮在最上層；拖曳可移動位置，雙指捏合可縮放。

## 四、7 天後續簽（免費簽名的限制）

- 免費 Apple ID 自簽的簽名**只有 7 天**，到期後 App 圖示還在，但點開會閃退或提示無法驗證。
  這是 Apple 對免費帳號的規定，換任何自簽工具（iTools、Sideloadly、AltStore、SideStore）都一樣。
- 續簽方法：把手機接回電腦，重複「二、用 iTools 簽名安裝」的步驟，
  用**同一個 Apple ID** 對同一個 IPA 重新簽名並覆蓋安裝，App 內的設定會保留。
- 同一台手機最多同時安裝 **3 個**自簽 App（用同一個免費 Apple ID 簽的都算）；
  每 7 天最多建立 10 個 App ID，超限時等幾天或換一個簽名用 Apple ID。
- 想免除 7 天續簽：付費 Apple Developer Program（US$99／年）簽名有效期 1 年，
  或用 TestFlight（每版 90 天）／正式上架 App Store（無天數限制）。

## 五、注意事項

- **用專門的簽名 Apple ID**：簽名時要把 Apple ID 密碼輸入第三方工具，
  請另外註冊一個只用來簽名的帳號，不要用綁定 iCloud、付款方式的主帳號；
  工具也只從官方網站下載，避免假冒版本竊取帳號。
- 本 App 不輸出任何聲音；Info.plist 宣告了 `audio` 背景模式，
  是為了讓子母畫面懸浮視窗在背景持續運作，不會中斷你正在播放的音樂或影片。
- 懸浮視窗的最終大小與位置由 iOS 系統決定，App 只能用 1600×160（10:1）的畫面比例決定它的形狀；
  浮出後可用雙指捏合再縮小，拖到右上角即可。
- 若按下「開啟懸浮時鐘」沒反應：先確認「自動啟動子母畫面」已開啟，
  並確認手機沒有開啟「螢幕使用時間」限制子母畫面；仍不行就關閉 App 重開再試。

## 專案結構

```
floating-clock-ios/
├── project.yml                        # XcodeGen 專案定義（產生 .xcodeproj）
├── .github/workflows/build-ipa.yml    # GitHub Actions：雲端編譯未簽名 IPA
├── README.md
└── FloatingClock/
    ├── FloatingClockApp.swift         # App 入口、音訊工作階段設定
    ├── ContentView.swift              # 主畫面：大時鐘、10:1 預覽條、設定
    ├── ClockPiPController.swift       # 子母畫面控制器（送幀、啟停）
    ├── ClockRenderer.swift            # 1600×160 時鐘畫面繪製
    ├── SettingsStore.swift            # 設定儲存（24/12h、秒數、顏色）
    ├── Info.plist
    └── Assets.xcassets/               # App 圖示
```

本機有 Mac 的話也可以直接建置：安裝 XcodeGen 後執行 `xcodegen generate`，
再用 Xcode 開啟產生的 `FloatingClock.xcodeproj` 即可。
