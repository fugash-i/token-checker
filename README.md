# token-checker

Claude の利用状況(レート制限の使用率)をメニューバーに表示する macOS アプリ(SwiftUI, macOS 14 以上)。

- メニューバーに使用率を表示し、クリックするとドーナツグラフとプログレスバーで詳細を見られる。
- 更新間隔は 30 秒〜30 分から選べる。ログイン時に自動起動する設定もある。
- 認証用のトークンはリポジトリに含まれず、macOS のキーチェーン(サービス名 `token-checker-oauth`)から読む。

## ビルド

```
./Scripts/build.sh                 # ./TokenChecker.app を作る
./Scripts/build.sh --user-install  # ~/Applications にもコピーする
```

`--install` は `/Applications` にコピーする。`--no-sign` で署名を省略できる。Swift Package Manager でビルドするため Xcode のプロジェクトファイルはない。
