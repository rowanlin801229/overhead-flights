# Overhead Flights（頭頂航班）

[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](./LICENSE)
![Platform: macOS](https://img.shields.io/badge/platform-macOS-black.svg)
![No dependencies](https://img.shields.io/badge/dependencies-none-brightgreen.svg)

A minimal **macOS screen saver** that quietly shows the nearest aircraft flying overhead.
極簡 **macOS 螢幕保護程式**：安靜顯示正飛過你頭頂的最近一班飛機。

[English](#english) · [繁體中文](#繁體中文)

![Overhead Flights demo](./portfolio/assets/overhead-flights-demo.gif)

🎬 Full demo video: [`portfolio/assets/overhead-flights-demo.mp4`](./portfolio/assets/overhead-flights-demo.mp4) (starts on an empty black screen, then fades in — that's by design)

---

## English

- Stays on screen continuously while a flight is in range (altitude refreshes every ~90s)
- Fully black when no flight is nearby
- **Start delay** stays whatever you set in System Settings (e.g. 20 min) — this project only replaces the screensaver **content**

> For AI agents: read [`SKILL.md`](./SKILL.md) and follow it — do not install an idle-watch agent.

### Download (easiest)

Get the latest **macOS zip** from [Releases](https://github.com/rowanlin801229/overhead-flights/releases):

1. Unzip → double-click **OverheadFlights.saver** (or copy it into `~/Library/Screen Savers/`)
2. If macOS blocks it: right-click → **Open**, or run  
   `xattr -dr com.apple.quarantine ~/Library/Screen\ Savers/OverheadFlights.saver`
3. **System Settings → Wallpaper → Change Screen Saver → Custom → OverheadFlights**
4. Keep your own **Start after…** delay
5. Preview full-screen once (Space). First run asks for location and saves it on this Mac only. Until then the screen stays black.

The zip also includes **Overhead Flights.app** (fullscreen preview; move mouse / press a key to quit).

### Build from source

Needs a Mac + [Xcode](https://developer.apple.com/xcode/) + internet.

```bash
git clone https://github.com/rowanlin801229/overhead-flights.git
cd overhead-flights
cd macos && ./build-and-install.sh
```

Or ask an AI with the repo open:

```text
Read SKILL.md (overhead-flights) and install the Overhead Flights screensaver on this Mac.
Don't change my screensaver's start delay — just install the .saver and tell me how to select it under "Custom".
```

### Optional: web preview

```bash
python3 -m http.server 8765
# http://localhost:8765  (needs localhost/https for geolocation)
```

### Data sources

| Purpose | Source |
|---------|--------|
| Aircraft position | [adsb.lol](https://adsb.lol) |
| Route / airline | [adsbdb](https://adsbdb.com) (credit: PlaneBase / David J Taylor, Edinburgh) |

Personal / non-commercial use; polls every ~90s. Location is stored only on your Mac after you confirm (or after the saver’s first-run location fix).

### 📖 Project structure

| Path | Description |
|------|--------------|
| `index.html` | All UI + data logic |
| `macos/` | Screen Saver build |
| `macos-app/` | Optional fullscreen App |
| `docs/overhead-flights-spec.md` | Product spec |
| `SKILL.md` | AI installation instructions |

### 📜 License

Code is [MIT licensed](./LICENSE). Live flight data comes from third-party APIs (adsb.lol, adsbdb) intended for personal / non-commercial use — please don't repurpose this into a commercial service.

### ⚠️ Limitations

- Unsigned build: friends may see a Gatekeeper prompt when installing
- macOS `.saver` only (no Windows build)
- On a new system, find it under **Custom**, not the landscape thumbnails row

### 🔗 Links

- Repo: [github.com/rowanlin801229/overhead-flights](https://github.com/rowanlin801229/overhead-flights)

---

## 繁體中文

- 在範圍內持續顯示（約 90 秒更新高度）
- 無飛機時全黑
- **啟動時間**請在系統設定裡自己設（例如 20 分鐘）— 本專案只替換螢保**內容**

> 給 AI：請讀 [`SKILL.md`](./SKILL.md)，照 skill 安裝，不要裝閒置監視 Agent。

### 下載安裝（建議）

到 [Releases](https://github.com/rowanlin801229/overhead-flights/releases) 下載最新 macOS zip：

1. 解壓 → 雙擊 **OverheadFlights.saver**（或拷到 `~/Library/Screen Savers/`）
2. 若系統擋：右鍵 → **打開**，或執行  
   `xattr -dr com.apple.quarantine ~/Library/Screen\ Savers/OverheadFlights.saver`
3. **系統設定 → 背景圖片 → 更改螢幕保護程式 → 自訂 → OverheadFlights**
4. **啟動時間**維持你自己要的
5. 用空白鍵全螢幕預覽一次；第一次會跟系統要定位並存在本機。尚未設定前會全黑。

zip 裡也有 **Overhead Flights.app**（全螢幕預覽；動滑鼠或按鍵結束）。

### 從原始碼編譯

需要 Mac + [Xcode](https://developer.apple.com/xcode/) + 網路。

```bash
git clone https://github.com/rowanlin801229/overhead-flights.git
cd overhead-flights
cd macos && ./build-and-install.sh
```

### 選用：網頁預覽

```bash
python3 -m http.server 8765
# http://localhost:8765
```

### 資料來源

| 用途 | 來源 |
|------|------|
| 飛機位置 | [adsb.lol](https://adsb.lol) |
| 航線／航司 | [adsbdb](https://adsbdb.com)（底層致謝 PlaneBase / David J Taylor, Edinburgh） |

非商業用途；約 90 秒輪詢。座標存在你自己的 Mac，不會寫死在公開程式裡。

### 📖 專案結構

| 路徑 | 說明 |
|------|------|
| `index.html` | 全部畫面與資料邏輯 |
| `macos/` | Screen Saver 建置 |
| `macos-app/` | 選用全螢幕 App |
| `docs/overhead-flights-spec.md` | 產品規格書 |
| `SKILL.md` | AI 執行說明 |

### 📜 License

程式碼採用 [MIT License](./LICENSE)。飛航資料由第三方 API（adsb.lol、adsbdb）提供，其條款以個人／非商業用途為前提，請勿改作商業服務。

### ⚠️ 限制

- 未簽名建置：分享時朋友可能看到 Gatekeeper 提示
- 僅 macOS `.saver`（非 Windows）
- 新系統請用 **自訂** 列表選取，不是風景縮圖那一排

### 🔗 Links

- Repo: [github.com/rowanlin801229/overhead-flights](https://github.com/rowanlin801229/overhead-flights)
