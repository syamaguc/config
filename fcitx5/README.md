# Fcitx5 / SKK (Arch Linux)

自宅 Arch と ThinkPad 共通。US 配列、Ctrl+Space、StickyShift、縦7候補、Source Han Sans JP。両端末から採取した設定を維持する（Super+Space 系は i3 と競合し得るため、必要なら別途見直す）。テンプレートは `templates/` 以下の4ファイルのみ。Fcitx5 は設定を書き換えるため Stow の対象外とし、実ファイルへコピーする。

`fcitx5-skk` の依存で `skk-jisyo` が導入される。辞書リスト、個人辞書、学習データは管理・削除しない。Neovim の skkeleton と macOS の AquaSKK は別管理。

## 既存環境への適用

```sh
cd ~/config
make status-fcitx5
# 設定 GUI を閉じ、入力中の文字を確定してから
fcitx5-remote -e
make apply-fcitx5 && fcitx5 -d
```

StickyShift のリンクがない場合は先に `make relink`。Fcitx5 が停止していることを確認してから適用する。実機のデスクトップ端末で実行すること。自動再起動する場合はログアウトして TTY で適用し、次回ログインで起動する。適用失敗時は原因を確認して `fcitx5 -d` で再起動できる。

`make status-fcitx5`（別名 `make plan-fcitx5`）は読み取り専用。コメントや空行の違いは無視する。classicui は3つのフォント値だけを比較する。他の3ファイルは設定値全体を比較する。差分があれば適用時に該当ファイルをテンプレートに置き換えるため、ローカル固有の追加設定があれば事前に差分を確認する。フォントが同じなら classicui のその他の設定を維持する。

変更する元ファイルは `$XDG_STATE_HOME/dotfiles-fcitx5/`（既定 `~/.local/state/dotfiles-fcitx5/`）の一意なバックアップディレクトリに保存する。既存 symlink は拒否。書き込みエラー時は書き込んだファイルを戻す。復旧は Fcitx5 を停止してバックアップ内の元ファイルをコピーし、`absent.txt` に記載された元々存在しなかったファイルを必要に応じて削除する。実行中の別プロセスによる変更、強制終了・停電時の完全なトランザクションは保証しない。

## 新規構築・更新・検査

- Arch の `make bootstrap` は4ファイルがすべて未作成のときだけ初期化する。既存設定が1つでもあれば全体を維持する。
- `make update` と `make relink` は Fcitx5 の設定を上書きしない。必要時に明示適用する。
- `make check` は辞書パッケージ・StickyShift リンク・設定状態を検査する。設定差分は情報として表示し、意図的な個別設定によって更新が失敗しないようにする。
- `make test-fcitx5` は一時ディレクトリで動くオフラインテスト。実際の GUI や日本語変換はログイン済み端末で確認する。
