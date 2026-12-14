# Firefox Minimal — Tokyo Night

Arch Linux / macOS (Apple Silicon)。`~/config/firefox/` に配置する。
Firefox Sync はブックマーク・履歴・拡張機能などを同期し、このフォルダは UI の CSS だけを管理する。

## 導入

1. Firefox の `about:config` で `toolkit.legacyUserProfileCustomizations.stylesheets` を `true` にする。
2. 必要に応じて `browser.compactmode.show=true`、`browser.uidensity=1`、`browser.toolbars.bookmarks.visibility=never` を設定する。`user.js.example` は参照用のみ。
3. 横タブを使用。ツールバーを右クリック → カスタマイズで不要なボタンを外し、必要な拡張機能をツールバーにピン留めする。拡張機能ボタン、メニュー、ウィンドウ制御は残す。
4. `about:support` の「プロファイルフォルダー」（ルート側。キャッシュ用ではない）のパスを控え、Firefox を完全終了する。
5. ターミナルで実行する（Python 3 が必要）。

```sh
cd ~/config
make list-firefox
# about:support で確認した実際の絶対パスに置換
FIREFOX_PROFILE='/path/to/actual/profile'
make apply-firefox FIREFOX_PROFILE="$FIREFOX_PROFILE"
```

既存の userChrome.css がある場合は、初回は停止する。内容を確認して置き換える場合だけ `FIREFOX_REPLACE=1` を追加する。元の CSS は `chrome/userChrome.css.before-dotfiles` として同じプロファイル内に保存され、アンインストール時に復元される。既存バックアップは上書きしない。

Firefox を再起動。横幅 850 CSS px 以上の横タブ環境ではタブと拡張機能を1行に寄せ、URL欄を小さくする。URL欄はマウスオーバー・フォーカスで広がる設計。狭いウィンドウ等では通常の2行表示になる。URLと接続先はログイン・決済時などに必ず確認すること。

## 操作

- URL入力: Linux Ctrl+L / Mac Ctrl+L（Karabiner の Firefox ルール有効時）。Mac の標準操作は Cmd+L だが左Cmdはskhdと競合するため、右Cmd+L または F6 も利用可。
- タブ: Ctrl+T, Ctrl+W, Ctrl+Tab（Mac の Ctrl+T/W は Karabiner 有効時。未設定時は Cmd+T/W）。
- Mac の Karabiner asset は Makefile でリンクされるが、Karabiner-Elements でルールの有効化が必要。`~/bin/keybinds firefox --source` で有効な変換を確認できる。
- 拡張機能は Firefox のパズルアイコンから管理。必要なものをピン留め。

## 安全モード（URLバー常時表示）

レイアウトが崩れる、URLバーが入力できない場合は Firefox を終了し、以下でCSSを切り替える。

```sh
make apply-firefox FIREFOX_PROFILE="$FIREFOX_PROFILE" FIREFOX_MODE=safe
```

通常モードへ戻す場合は `FIREFOX_MODE=minimal`。

## 解除 / 確認

```sh
make status-firefox FIREFOX_PROFILE="$FIREFOX_PROFILE"
make uninstall-firefox FIREFOX_PROFILE="$FIREFOX_PROFILE"
```

Firefoxを再起動する。解除はこのリポジトリのリンクのみを対象にし、バックアップがあれば復元する。CSS自体を完全に無効化したい場合は about:config の `toolkit.legacyUserProfileCustomizations.stylesheets` を false に戻す（他のCSSも無効になるので注意）。手動設定した表示密度等は必要に応じて Firefox 内で戻す。

## 更新 / 管理方針

リポジトリ内の CSS を編集して Firefox を再起動するだけで反映される。別端末では初回のみ各プロファイルにリンクする。リポジトリを移動したらリンクを再作成すること。既存リンクが旧パスを指す場合は手動で確認する。

Makefile の個別ターゲットから適用する。Stow / make bootstrap / make update には組み込まない。従来の `firefox/install.sh` も利用できる。既存の Firefox データ、prefs.js、user.js、userContent.css、extensions、Cookie、パスワード、閲覧履歴は変更しない。userContent.css はサイトの見た目を変えないため同梱しない。

userChrome.css は Firefox の非公式カスタマイズ機構。内部 UI の変更で動かなくなる場合がある。実機の描画検証は未実施。安全モードまたは解除で復旧できる。

参考: https://support.mozilla.org/en-US/kb/firefox-advanced-customization-and-configuration
