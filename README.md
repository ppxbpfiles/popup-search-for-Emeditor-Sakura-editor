# popupJump マクロ

対象ファイル:

- `popupJump-emeditor.jsee`
- `popupJump-sakura.js`
- `Select-PsearchMatch.ps1`

## 概要

- `popupJump-emeditor.jsee` は EmEditor 用のネイティブ popup 実装です。
- `popupJump-sakura.js` は Sakura Editor 用のラッパーで、ネイティブ popup ではありません。
- Sakura 版は `Select-PsearchMatch.ps1` を使って候補一覧の GUI と検索処理を行います。

## EmEditor 版

対象:

- `popupJump-emeditor.jsee`

特徴:

- 選択文字列があればそれを使います。
- 選択がなければカーソル上の単語を使います。
- EmEditor のネイティブ popup menu を出します。
- 選んだ行へジャンプして、一致語を選択します。

補足:

- PowerShell には依存しません。
- `Select-PsearchMatch.ps1` は使いません。
- 操作感と挙動設計は、Mery の `popupJump.js` を参考にしています。

## Sakura Editor 版

対象:

- `popupJump-sakura.js`

特徴:

- WSH マクロです。
- 選択文字列があればそれを使います。
- 選択がなければカーソル上の単語を使います。
- `Select-PsearchMatch.ps1` を呼び出します。
- PowerShell の共有ピッカーで候補一覧を出します。
- 選んだ行へジャンプして、一致語を選択します。

補足:

- Sakura Editor 側ではネイティブ popup menu は使っていません。
- そのため、EmEditor 版とは同名でも実装方式は異なります。
- `Select-PsearchMatch.ps1` は、Sakura の `$M` を使って `popupJump-sakura.js` と同じフォルダから解決します。
- Sakura 版は PowerShell ピッカーを非同期で起動し、結果ファイルを待ってからジャンプします。

## 参考

- 発想の大元は、xyzzy 用にfukaeさんが作られた `psearch.l` です。
- popup-search(xyzzy)（Wayback Machine）: https://web.archive.org/web/20130108172225/http://www5e.biglobe.ne.jp/~fukafuka/xyzzy/script/index.html#psearch
- 秀丸マクロライブラリ `psearch`: https://hide.maruo.co.jp/lib/macro/psearch.html
- ohtorii 氏: http://d.hatena.ne.jp/ohtorii/
- ohtorii 氏 GitHub: https://github.com/ohtorii
- EmEditor 版は、MeryWiki の「ポップアップメニューで検索先にジャンプ」 `popupJump.js` を参考にして作成しています。
- MeryWiki 該当ページ: https://www.haijin-boys.com/wiki/%E3%83%9D%E3%83%83%E3%83%97%E3%82%A2%E3%83%83%E3%83%97%E3%83%A1%E3%83%8B%E3%83%A5%E3%83%BC%E3%81%A7%E6%A4%9C%E7%B4%A2%E5%85%88%E3%81%AB%E3%82%B8%E3%83%A3%E3%83%B3%E3%83%97
- Sakura 版は、共通 GUI として `Select-PsearchMatch.ps1` に依存しています。

## ライセンス

- このフォルダ内で今回作成・調整した `popupJump-emeditor.jsee`、`popupJump-sakura.js`、`Select-PsearchMatch.ps1` は MIT 扱いです。
- 参考元として参照した Mery の `popupJump.js` 自体には、このライセンスは適用されません。
