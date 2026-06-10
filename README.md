# WaterGame 🐸

어릴 적 문방구 워터게임(물 채운 링토스 장난감 폰)을 아이폰에서 그대로 — SwiftUI + SpriteKit.

![screenshot](docs/screenshot.png)

## 조작

- **양옆 노란 버튼 꾹**: 물줄기 분사 → 링이 떠오른다
- **링을 분홍 기둥에 꿰면 성공** (링은 3D 토러스라 기둥에 차곡차곡 쌓인다)
- **기기 기울이기**: 물탱크 중력이 따라 기울어짐 (CoreMotion)
- **흔들기**: 물이 출렁이며 링이 흩어짐 (시뮬레이터는 ⌃⌘Z)
- 키패드와 D패드는 실물처럼 그냥 장식

## 빌드

```bash
brew install xcodegen
xcodegen generate
open WaterGame.xcodeproj   # ⌘R
```
