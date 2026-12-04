# 衛星影像變化比較原型

以 Flutter 製作的影像比較示範：從本機選取較早與較新的兩張影像，調整差異門檻，將可能變化的像素標成紅色，並計算像素比例。支援 Web 與 Android。

## 執行方式

安裝 Flutter 後，在專案根目錄執行 `flutter pub get`，再使用 `flutter run -d chrome` 開啟 Web 版。Android 可連接手機或模擬器後執行 `flutter run`。

## 限制

此原型採用像素差異，不含 LiteEfficientSAM-FG 深度學習模型，不能視為論文實驗結果或精確地表偵測。比較影像應為同地區、同尺寸且已對齊；光線、雲層、季節及配準誤差都可能造成誤判。
