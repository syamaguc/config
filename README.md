# Dotfiles

[![Bootstrap Test](https://github.com/syamaguc/config/actions/workflows/bootstrap-test.yml/badge.svg)](https://github.com/syamaguc/config/actions/workflows/bootstrap-test.yml)

Arch Linux / macOS (Apple Silicon) の個人用 dotfiles。GNU Stow・mise・Makefile で管理し、Tokyo Night で統一する。

## Setup

初回のみ、Arch Linux は `sudo pacman -Syu --needed git make curl sudo`、macOS は Xcode Command Line Tools と [Homebrew](https://brew.sh/) を準備する。一般ユーザーで実行すること。

```sh
git clone https://github.com/syamaguc/config.git ~/config
cd ~/config
make bootstrap
```

既存環境の更新（両 OS 共通）：

```sh
cd ~/config
git pull --ff-only
make update
```

## Commands

| Command          | Description                                           |
| ---------------- | ----------------------------------------------------- |
| `make bootstrap` | 初回構築                                              |
| `make update`    | パッケージ導入・再リンク・mise / ランタイム更新・検査 |
| `make relink`    | 設定の再リンク                                        |
| `make check`     | 環境・設定・共通スモークテスト                        |
| `make help`      | その他のコマンド                                      |
| `make apply-maccy` | Maccy の設定を明示適用（macOS の実機のみ） |
| `make install-alacritty` / `make upgrade-alacritty` | Mac の公式 DMG 導入・更新 |
| `make list-firefox` | Firefox プロファイル一覧 |
| `make apply-firefox FIREFOX_PROFILE=...` | Firefox の UI 設定を明示適用 |
| `make status-fcitx5` / `make apply-fcitx5` | Arch の SKK 設定の差分確認・明示適用（[手順](fcitx5/README.md)） |

総合テスト：`make check && make test-contract`

- Arch の `make update` はシステム全体を更新し、必須 AUR を導入する。macOS の既存 Brew パッケージの更新は `make upgrade-packages`。
- Arch は paru を自動導入し、`pkg/package.aur.txt` を必須とする。任意 AUR は `make install-optional`（公式パッケージ更新を含む）。`make upgrade-packages` で管理対象 AUR も更新する。
- ThinkPad はホスト名で自動判定（明示指定は `PROFILE=thinkpad`）。i3 / Polybar の表示も `ThinkPad-E14-Gen3` ならコンパクト設定（36px）、その他は通常設定（60px）を選択する。`bash ~/.config/polybar/launch.sh --profile` で確認できる。余白は `i3/.config/i3/gaps/` で管理する。設定反映は `make relink` 後に `i3-msg reload`。
- 既存設定は事前にバックアップ。競合確認は `make plan-update`。GUI 権限は別途対応。Mac では初回 `make install-alacritty` を `make bootstrap` の前に実行する（詳細は [構築手順](README-BOOTSTRAP.md)）。

## Codex 共通の作業方針

Arch Linux と macOS は [codex/.codex/AGENTS.md](codex/.codex/AGENTS.md) を共用する。既存環境は各端末でリポジトリを更新し、ルートから次を実行する。

```sh
make plan-update STOW_PACKAGES=codex
make relink STOW_PACKAGES=codex
ls -l ~/.codex/AGENTS.md
```

標準の Codex ホームを想定。リンク対象は指示書だけで、認証情報、履歴、config.toml は各端末に残る。既存の実ファイルと競合したら内容を比較してから手元で退避・統合する。以後は git pull で内容が更新される。新規セッションで読み込みを確認する。CODEX_HOME を変更している場合や AGENTS.override.md がある場合は読み込み元も確認する。

プロジェクト固有の手順は各リポジトリの AGENTS.md に置く。ここで定めた CI 方針は Codex が設計する際の指針で、実行条件は各リポジトリのワークフローで制御する。

## Git のコミット文を作る（gci）

Arch Linux と macOS の初回設定。共有 tmux で使う場合は Linux 側で実行する。

```sh
cd ~/config
make relink
mise install npm:@openai/codex
codex login
codex login status
```

ChatGPT アカウントでログインする。ブラウザを開けない SSH 環境では `codex login --device-auth` を利用できる。追加購入を避けるには ChatGPT の「設定 → 使用状況」で自動リチャージをオフにして残高も確認する。Plus の上限到達後、保有クレジットが自動消費される場合がある。gci は残高や購入設定を変更しない。

```sh
git add -p
git diff --cached
gci
```

- `gci` は英語の Conventional Commit 案を Git エディタで開く。Neovim で確認し、`:wq` で確定、`:cq` で中止する。通常の `gc` はそのまま使える。自動で add や push は行わない。
- `gci -p` は生成して表示するだけ。再度 `gci` を実行すると別の生成になる。
- ステージ済み差分を OpenAI に送る。バイナリ、主要なロックファイル、Notebook は文案の対象外だが、コミットには含まれる。対象が 100 件または 24,000 バイトを超える場合、機密ファイル名や認証情報の一部を検出した場合は送らない。検出には漏れがあるため、外部送信できない変更には `gc` を使う。
- ChatGPT ログインを確認できた場合だけ GPT-6 Luna（low）で `codex exec` を 1 回起動する。API キー等の環境変数がある場合、認証不明、利用制限、タイムアウト（生成 45 秒）、形式不正時は手動コミットに戻る。プレビュー時はエラー終了する。gci 自体は再試行しない。CLI 内部の通信リトライは別途発生しうる。

### 利用枠を確認する

`codex-usage` で Codex の利用枠を表示する。Git リポジトリの外でも使える。上記の ChatGPT ログインが必要。API キーの登録は不要。

- Codex CLI の [app-server](https://developers.openai.com/codex/app-server/) に標準入出力で接続し、アカウントの使用率と残り、リセット日時（日本時間）と残り時間を枠ごとに表示する。推論・追加購入・リセット操作は行わない。
- 今日・昨日・一昨日は日本時間の日付と API の日別集計ラベルを照合する。集計の境界が日本時間の午前 0 時とは限らない。日別データを取得できなければ「未取得」と表示する。gci 単独の集計ではない。
- 初回はリセット時刻と枠の長さから開始時刻を推定し、今期の平均消費率を残り時間に当てはめる。経過が短い間は判定保留。同じ枠で観測が 5 時間枠は 1 時間、週間枠は 24 時間以上たまると、直近最大 72 時間の使用率の増分を使う。100% 以上なら不足見込み。日別トークン数から使用率には換算しない。
- コマンド実行時だけ `${XDG_CACHE_HOME:-~/.cache}/codex-usage/` に時刻と使用率を保存する。履歴は端末・アカウント別で、識別できない場合は保存しない。常駐処理は不要。

## GitHub の利用量を確認する

`make relink STOW_PACKAGES=bin` 後、Python 3 と GitHub CLI（`gh auth status` で github.com の認証を確認）で利用できる。対象はログイン中の個人アカウント。組織の請求は含まない。読み取り専用で、認証情報や明細を独自に保存しない。

```sh
github-usage
github-usage --top 5 --plan pro
github-usage --repo mtg-portfolio
github-usage --local example-a --local example-b
```

- [個人の利用明細 API](https://docs.github.com/en/rest/billing/usage#get-billing-usage-report-for-a-user) が必要。fine-grained token ではアカウントの Plan 読み取り権限を使う。公開設定の判別には対象リポジトリのメタデータ、`--repo` には Actions 読み取りも必要。プランを検出できない場合は実際の契約に合わせて `--plan free` または `--plan pro` を指定する。
- Actions は非公開の標準ランナーの割引前金額と対象のサンドボックス計算量を合算。[プランの月間枠](https://docs.github.com/en/billing/reference/product-usage-included)（Free $12、Pro $18）と比較し、残りを標準 Linux 換算（$0.006/分）で表示する。公開の標準ランナーは除外。公開設定不明や標準外のランナーを別掲する。無料対象のジョブや反映遅延により誤差が出る。
- UTC 月初からの平均で月末を予測する。最初の24時間は予測を保留。`--local` は指定先の今後の標準ランナー利用をすべて止めた場合の試算。実行済み分は残り、CI を残す場合の削減幅は小さくなる。設定変更やジョブ移行は行わない。
- Git LFS・Packages の転送、Codespaces の計算、保存量、その他の SKU と割引後合計、REST API の残り回数も表示。保存量は月内の GB 時間をその月の総時間で割った値または API の月単位の値。`--repo` は現在の Actions キャッシュと期限内の成果物を追加取得する。
- 明細なしはゼロと断定せず、単位や種類が不明な項目は元の単位で表示。料金や上限の変更、割引、予算による停止条件は [GitHub Billing](https://github.com/settings/billing/usage) で確認する。

## Configuration

| Path                   | Description             |
| ---------------------- | ----------------------- |
| [`pkg/`](pkg/)         | OS 別パッケージ         |
| [`mise/`](mise/)       | 開発ランタイム          |
| [`Makefile`](Makefile) | Stow 対象・プロファイル |
| [`scripts/`](scripts/) | 構築・検査・CI          |
| [`bin/`](bin/)         | 個人用コマンド          |

Stow の管理対象は Makefile に定義する。`firefox/` と `maccy/` は Stow 管理外のアプリ固有設定。適用は `make apply-firefox` / `make apply-maccy` で明示する。Firefox の詳細は [個別の導入手順](firefox/README.md)。`scripts/` と `pkg/` は Stow パッケージではない。

### Fonts

JetBrainsMono Nerd Font に統一。Arch は Source Han Sans JP・Liberation・Noto Color Emoji を追加し、macOS は OS 標準の日本語・絵文字フォントを利用する。旧フォント（Hack Nerd Font / Noto Sans CJK など）は `make update` で新フォントを導入してから、個別にアンインストールする。パッケージ一覧からの削除だけでは既存環境から削除されない。

## Keybindings

`Leader` = `Space` (Neovim)、`Prefix` = `Ctrl+a` (tmux)。複数のキーを空白で区切った表記は順番に入力する。

### Desktop (i3 / AeroSpace / yabai fallback)

Mac は AeroSpace を標準とし、yabai / skhd の設定も残す。初回の切り替えはログイン中の Mac で実行する（CI では実行しない）。

```sh
# After make relink, while AeroSpace is running (migration from native login item):
aerospace reload-config
~/bin/wm-switch aerospace
# Switch back, including the next login:
~/bin/wm-switch yabai
~/bin/wm-switch status
```

AeroSpace の `start-at-login` は false 固定。`wm-switch` はユーザーの LaunchAgent を作成・解除し、yabai / skhd のサービスと排他的に管理する。設定ファイルやパッケージは削除しない。macOS のログイン項目に手動追加した AeroSpace は削除すること。`wm-switch` は実機の GUI セッションでのみ利用する。切り替え後に再ログインして確認する。

Mac の Gyazo は `Cmd+Shift+P`、全画面は `Cmd+Esc`、リサイズは `Cmd+R`、レイアウトは `Cmd+O` → `H/V/S/T/F`。Accordion は i3 の stacking / tabbed に近いが同一ではない。

`Mod` = Linux Super / Mac 左 Cmd。以下の操作キーは両 OS 共通。

| Key | Action | Linux / macOS |
| --- | --- | --- |
| `Mod+Enter` | Alacritty を開く | 両 OS |
| `Mod+Alt+Enter` | Ghostty を開く | 両 OS |
| `Mod+Space` | アプリ起動 | Rofi / choose-gui |
| `Alt+Space` | キーバインド検索 | Rofi / choose-gui |
| `Mod+Shift+Space` | クリップボード履歴 | Greenclip / Maccy |
| `Alt+Shift+Q` | 電源メニュー | Rofi / choose-gui |

Mac の UI は `bin/bin/choose-menu`、Maccy の設定は `maccy/apply.sh` で管理する。`make bootstrap` / `make update` は GUI を起動しない。初回または設定変更時のみ、実機で `make apply-maccy` を実行する（Maccy を終了して設定を書き換え、再起動する。履歴上限は200件）。ログイン時起動、アクセシビリティ権限、機密アプリの除外は手動設定。Spotlight の Cmd+Space、スクリーンショット／Visual Intelligence の Cmd+Shift+Space は競合する場合に無効化する。

`~/bin/keybinds firefox --source` で有効な Karabiner プロファイル由来のキーを確認できる。`--quiet` は案内だけを抑制し、警告・エラーは残す。複雑な条件付き変換や拡張機能のキー、OSの競合は自動評価しない。Karabiner の asset JSON は有効化前のテンプレートなので、実際の選択プロファイルを参照する。

### Neovim

[LazyVim](https://github.com/LazyVim/LazyVim) + fzf-lua + SKK。
通常モードが基本。LSP 関連は対応するサーバーが有効なバッファで利用できる。

| Key                            | Action                                      |
| ------------------------------ | ------------------------------------------- |
| `Ctrl+s`                       | 保存                                        |
| `Leader q` / `Leader Esc`      | 現在のウィンドウを閉じる（未保存時は確認）※ |
| `Leader Space` / `Leader f f`  | ファイル検索（プロジェクトルート）          |
| `Leader /`                     | プロジェクト内の文字列検索                  |
| `Leader f w`                   | カーソル下の単語を検索 ※                    |
| `Leader ,`                     | バッファ一覧                                |
| `Shift+h` / `Shift+l`          | 前 / 次のバッファ                           |
| `Leader b d`                   | バッファを閉じる                            |
| `Ctrl+h/j/k/l`                 | ウィンドウ移動（通常モード）                |
| `Leader -` / `Leader \|`       | 下 / 右に分割                               |
| `gd` / `gr`                    | 定義 / 参照へ移動                           |
| `K`                            | ドキュメント表示                            |
| `Leader c a` / `Leader c r`    | コードアクション / リネーム                 |
| `Leader c f`                   | フォーマット                                |
| `[d` / `]d`                    | 前 / 次の診断                               |
| `Leader g g`                   | Lazygit                                     |
| `Leader a a`                   | Copilot Chat の開閉                         |
| `Ctrl+j`                       | SKK 切り替え（挿入・コマンドラインモード）※ |
| `Ctrl+n` / `Ctrl+p` / `Ctrl+y` | 補完候補の次 / 前 / 確定（挿入モード）      |
| `Leader s k`                   | キーマップ検索                              |

※ 独自設定。その他は LazyVim / 有効化した Extras の設定。

### Alacritty

| Key                             | Action                   |
| ------------------------------- | ------------------------ |
| `Ctrl+Shift+c/v`                | コピー / ペースト        |
| `Ctrl+=` / `Ctrl+-` | フォント拡大 / 縮小      |
| `Ctrl+0`                  | フォントサイズをリセット |
| `Shift+Esc`                     | Vi モード切り替え        |
| `Ctrl+Shift+f/b`                | 前方 / 後方検索          |

### Ghostty（Alacritty と併用）

Ghostty は Arch の公式パッケージ / Homebrew cask で導入し、`ghostty/.config/ghostty/config.ghostty` を両 OS で共有する（1.4.x での利用を想定）。Tokyo Night、JetBrainsMono Nerd Font Mono、透過85%、余白12、左Option=Altを Alacritty に合わせる。文字サイズは 4K 向けに Ghostty で 18pt、Alacritty で 14pt。既存の Alacritty 設定・起動キーは変更しない。

両 OS で `git pull --ff-only` → `make plan-update` → `make install` → `make relink`。macOS の Applications に既存の Ghostty があれば Brewfile は再インストールしない。初回起動で同名の設定が生成されて Stow が競合を報告した場合は、内容を確認して別名にバックアップしてから再実行する。macOS の `~/Library/Application Support/com.mitchellh.ghostty/` や旧 `~/.config/ghostty/config` に設定が残っている場合も確認する（後から読み込まれる設定が優先される）。透過の変更は完全終了・再起動が必要。

`i3-msg reload` / `aerospace reload-config` 後、Super/Cmd+Alt/Option+Enter で Ghostty を開く。共有開発環境には両 OS から `ide` で再接続する。既に tmux が起動中なら Prefix R で設定を再読み込みする。

| Key | Action |
| --- | --- |
| `Ctrl+Shift+c/v` | コピー / 貼り付け |
| `Ctrl+=/-/0` | フォント拡大 / 縮小 / リセット |
| `Ctrl+Shift+f` | 検索を開く |
| `Ctrl+Shift+b` | 検索の前の一致（検索中） |
| `Ctrl+a Esc` | tmux の Vi コピーモード（Alacritty の Shift+Esc の代わり） |

Ghostty は履歴をバイト単位で管理するため50 MBを設定（tmux の履歴50,000行は維持）。検索・Viモードの動作は Alacritty と完全には一致しない。明示キーバインドは `keybinds ghostty` で確認できる。

### Yazi（画像プレビュー）

Yazi は Arch と Mac の両方に導入する。Tokyo Night 配色、プレビュー50%（親:一覧:プレビュー = 1:3:4）、最大1920×1080のプレビューを設定する。外部テーマ・プラグインは不要。既存の ranger はそのまま残す。通常の JPG / PNG / WebP は Yazi 自身で表示し、追加形式には ImageMagick を利用できる。

`yazi ~/Pictures` で開き、h/j/k/l で移動、Space で選択、q で終了。プレビューはファイルにカーソルを合わせるだけ。既定の操作は F1 / ~ で確認できる。

#### Mac の Ghostty から自宅 Linux の画像を確認する

Arch の `ghostty` は `xterm-ghostty` terminfo も導入する。直接 SSH で接続して端末タイプのエラーが出る場合は、Linux 側で `infocmp xterm-ghostty` を確認する。未導入の他の接続先では [公式の terminfo 手順](https://ghostty.org/docs/help/terminfo) を利用する。

1. Mac の Ghostty を開く。tmux への自動接続を尋ねられたら n を選ぶ。
2. `ssh linux` で接続（Linux 側でも既存 tmux への接続を尋ねられたら n）。
3. `ya env` で画像アダプターを確認（期待値: `Drivers.matches: Kgp`）。`yazi` を起動し画像にカーソルを合わせる。
4. SSH を抜けて、Mac の Ghostty から新しいテスト用 tmux サーバーで検証する。既存の ide セッションは終了しない。

```sh
tmux -L yazi-test -f ~/.tmux.conf new-session
ssh linux
ya env
yazi
```

必要に応じて Linux 側でも新しい tmux サーバーを同じ手順で個別に検証する。新規サーバーで成功したら Mac 側・Linux 側の既存 tmux は Prefix R で再読み込みし、Ghostty から再接続、新しいペインで試す。うまくいかない場合は作業終了後に該当する tmux サーバーを再起動する（実行中の全セッションが終了するため注意）。

[公式 Yazi 画像プレビュー手順](https://yazi-rs.github.io/docs/image-preview/) に従い、tmux の可視ペインに対する制御シーケンスの passthrough と、大きな画像用の入力バッファ上限100MiB、端末判定用の環境変数更新を有効にする。信頼できるプログラム・接続先で利用すること。Alacritty は Kitty 画像プロトコルを実装していないため、同じ設定でも Mac 上の Alacritty では実画像の表示はできない。GUI の表示と SSH 経由の実画像は実機確認が必要。

### tmux

| Key                               | Action                                  |
| --------------------------------- | --------------------------------------- |
| `Prefix f`                        | 共有 ide でプロジェクトを検索・再開     |
| `Prefix Space`                    | セッション・ウィンドウ一覧              |
| `Prefix c`                        | 新規ウィンドウ                          |
| `Prefix n`                        | 次のウィンドウ（標準）                  |
| `Prefix 1–9`                      | ウィンドウ選択                          |
| `Prefix \|` / `Prefix -`          | 左右 / 上下にペイン分割                 |
| `Prefix h/j/k/l`                  | ペイン移動                              |
| `Prefix H/J/K/L`                  | ペインサイズ変更                        |
| `Prefix z`                        | ペイン最大化 / 復元                     |
| `Prefix Ctrl+w` / `Prefix Ctrl+q` | ペイン / ウィンドウを閉じる（確認あり） |
| `Prefix Esc`                      | コピーモード                            |
| `v` / `V` / `Ctrl+v`              | 文字 / 行 / 矩形選択（コピーモード）    |
| `y` / `Enter`                     | コピーして終了（コピーモード）          |
| `Prefix p`                        | tmux バッファを貼り付け                 |
| `Prefix d`                        | デタッチ                                |
| `Prefix R`                        | 設定再読み込み                          |

`Prefix p` は貼り付け、`Prefix l` は右ペイン移動に変更済み。ウィンドウの切り替えには番号や一覧を利用する。コピーは OSC 52 を利用する。

### IDE セッション（自宅 Linux・会社 Mac 共通）

**旧サービスからの移行は Linux 側の config 更新前に一度だけ行う。** Notebook を保存し、実行中の処理を終えてから以下を実行する。停止するとカーネルのメモリ上の状態は失われる。autotiling と他のユーザーサービスは維持する。

```bash
cd ~/config
systemctl --user disable --now jupyterlab.service keiba-science.service
# このリポジトリを指す旧 Stow リンクだけを外す
for unit in jupyterlab.service keiba-science.service; do
  link="$HOME/.config/systemd/user/$unit"
  if [[ -L "$link" && "$link" -ef "$PWD/systemd/.config/systemd/user/$unit" ]]; then
    unlink "$link"
  fi
done
systemctl --user daemon-reload
```

keiba-analysis と keiba-science も `make run` 対応版に更新する。

Linux → Mac の順に両方で `cd ~/config && git pull --ff-only && make relink` を実行。新しい Ghostty で既存 tmux への接続を聞かれたら `n` を選び、`ide` を実行する。Mac は SSH エイリアス `linux` を使って Linux 上の同じ tmux に直接接続する。Linux は util-linux の flock を使用する。

#### プロジェクトの開き方

1. `ide` で接続する。新規セッションは Work だけで始まる。既存セッションではペインやプロセスを維持し、旧プロジェクト名を初回だけ更新する。既存の tmux は Linux で `Ctrl+a R` を押して設定を再読込する。
2. `Ctrl+a f` で ghq 管理下の全所有者のリポジトリと `~/config`、`~/wallpaper-lab` を検索する。Windows もここから選べる。新しいリポジトリは Linux で `ghq get owner/repo` を実行すると次の検索に現れる。
3. Enter で開く。既に開いたパスならそのウィンドウへ戻る。`Ctrl+a Space` にリポジトリ名を表示し、同名なら親ディレクトリ名を付ける。番号は開いた順に割り当てる。`Ctrl+a 数字` も引き続き使える。
4. 左は作業用、右上で `make run`、右下で必要なら `codex` を実行する。Makefile に `comfy-run:` があると、その専用ペインも追加する。シェル以外のアプリは自動起動しない。
5. `Ctrl+a d` で離席し、別の端末から `ide` で再開する。同時接続時は画面選択と入力も共有する。Mac 単独の作業は別タブで `ide mac`。Linux の既存の `ide` が他用途なら `ide-shared` を使う。

リポジトリのルートに任意の `.ide.toml` を置くと新規ウィンドウの構成を変更できる。先頭は shell、合計 1〜5 ペイン。shell と codex 以外は make のターゲット名をラベルにする。コマンドは実行しない。既存のペイン構成を変更する場合は作業を保存してからそのウィンドウだけ閉じ、再度選択する。

```toml
[layout]
panes = ["shell", "run", "comfy-run", "codex"]
```

#### Mac のポート転送

Linux → Mac の順で更新し、古い転送を終了してから Mac で `ide` に再接続する。専用の SSH コントロールソケットで接続中だけ約 3 秒ごとに Linux の待受を検出する。SSH で多重化とローカル転送が許可されていることが前提。常駐サービスは不要。

- **make と表示されたペイン**の子プロセスの TCP 待受（1024 以上、ループバックまたは全アドレス）を Mac の `127.0.0.1` の同じポートへ転送する。例えば 4321 なら http://127.0.0.1:4321/ を開く。停止後は次の検出で解除する。サーバーは Linux のループバックにバインドすることを推奨する。
- 通常シェルや Codex ペイン、切り離されたデーモン、コンテナ側だけで待ち受けるサービスは対象外。起動用ペインでは対象プロセスの補助ポートも転送される。
- Mac で競合するポートは上書きせず再試行する。状態は Mac の `~/.cache/ide/ports.log`（XDG_CACHE_HOME 設定時はその配下）、検出結果は Linux の `python3 ~/bin/ide-ports.py scan` で確認する。

## CI

[GitHub Actions](https://github.com/syamaguc/config/actions) は変更内容で Quick CI / Full CI を選択する。PR・main push は軽量検査（Markdown のみなら判定のみ）、構築関連の PR・毎週月曜09:00 JST・手動実行は Arch Linux (x86_64) / macOS (ARM64) の初期構築・更新を含む全検査。main へのマージ後はフル検査を重複実行しない。プラグインの実動作診断は `make test-nvim` で任意実行。Intel Mac は現在 CI 対象外。GUI・音声・実機固有の機能は手動確認する。

詳細: [Bootstrap / Update / CI](README-BOOTSTRAP.md)

## 定期実行用の GitHub Deploy Key

`make relink` で `~/bin/automation-key` を配置する。OpenSSH、Git、Python 3.9 以上を使用。リポジトリ名だけなら syamaguc 所有として扱い、他の所有者は owner/repo を指定する。

```sh
~/bin/automation-key create mtg-portfolio
~/bin/automation-key register mtg-portfolio --write
~/bin/automation-key test mtg-portfolio
~/bin/automation-key list
```

- create はパスフレーズなしの Ed25519 鍵を `~/.ssh/automation/<owner>/<repo>/` に作る。既存の鍵は上書きしない。出力は公開鍵だけで、再表示は `automation-key show mtg-portfolio`。秘密鍵は共有・コミットしない。
- register と revoke は GitHub CLI の管理権限が必要。register は既定で読み取り専用。自動 push が必要な場合だけ --write を付ける。ブラウザなら対象リポジトリの Settings → Deploy keys → Add deploy key に公開鍵を登録する。書き込みが必要なら Allow write access を選択。
- test は HEAD の読み取りを検証する。初回のホスト鍵は [GitHub 公式の指紋](https://docs.github.com/en/authentication/keeping-your-account-and-data-secure/githubs-ssh-key-fingerprints) と照合して known_hosts に登録しておく。
- 実行例は `~/bin/automation-key run mtg-portfolio -- git ls-remote git@github.com:syamaguc/mtg-portfolio.git HEAD`。run は子プロセスの Git が使う SSH 鍵を指定し、個人の SSH 設定・エージェントを使用しない。標準の github.com SSH URL を使うこと。管理用 gh は実行時に不要。同一ユーザーのファイルアクセス自体は隔離されないため、信頼できるコードに限る。

停止後は対象の公開鍵に一致する GitHub 側の登録を先に解除し、ローカルの鍵ペアを削除する。手動解除は Settings → Deploy keys から行う。delete 単独では GitHub 側の登録は残る。

```sh
~/bin/automation-key revoke mtg-portfolio --yes
~/bin/automation-key delete mtg-portfolio --yes
```

オフラインテストは `python3 scripts/tests/automation-key-test.py`。一時ディレクトリに使い捨ての鍵を作り、Git と gh の通信を模擬する。
