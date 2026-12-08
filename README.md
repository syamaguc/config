# Dotfiles

[![Bootstrap Test](https://github.com/syamaguc/config/actions/workflows/bootstrap-test.yml/badge.svg)](https://github.com/syamaguc/config/actions/workflows/bootstrap-test.yml)

Arch Linux を中心とした個人用の環境構築・設定管理リポジトリ。
Makefile、GNU Stow、mise を使用して、パッケージの導入、設定ファイルの配置、開発環境の構築を行う。

**設計方針:** パッケージ・設定・検査項目を追加する際は、原則として定義ファイルだけを編集する。共通処理や CI の実行ロジックにアプリケーション固有の処理を追加しない。

## 目次

- [対応環境](#対応環境)
- [セットアップ](#セットアップ)
- [コマンド一覧](#コマンド一覧)
- [ディレクトリ構成](#ディレクトリ構成)
- [変更時に編集するファイル](#変更時に編集するファイル)
- [パッケージの追加・削除](#パッケージの追加削除)
- [設定ファイルの追加・変更](#設定ファイルの追加変更)
- [開発環境の変更](#開発環境の変更)
- [検査項目の追加・変更](#検査項目の追加変更)
- [GitHub Actions](#github-actions)
- [変更時の作業フロー](#変更時の作業フロー)
- [トラブルシューティング](#トラブルシューティング)
- [保守ルール](#保守ルール)

## 対応環境

| OS         | パッケージ導入            | Dotfiles 配置 | `make check` | Bootstrap CI |
| ---------- | ------------------------- | ------------- | ------------ | ------------ |
| Arch Linux | pacman                    | GNU Stow      | 対応         | 対応         |
| Ubuntu     | apt（マニフェストが必要） | GNU Stow      | 未対応       | 未対応       |
| macOS      | Homebrew                  | GNU Stow      | 未対応       | 未対応       |

Ubuntu と macOS は Makefile に分岐があるが、Arch Linux と同等の動作保証はない。Ubuntu 用の `pkg/package.apt.txt` が存在しない場合は、復元または作成してから使用すること。

## セットアップ

### 初回構築（Arch Linux）

OS のインストール、ネットワーク接続、一般ユーザー、sudo の設定が完了していることを前提とする。root で dotfiles を配置しない。

```sh
sudo pacman -Syu --needed git make stow curl

git clone https://github.com/syamaguc/config.git ~/config
cd ~/config

make install
make plan
make link
make setup
make check
```

`make plan` でリンクの競合を確認してから `make link` を実行する。既存の設定ファイルに競合がある場合は、内容を確認してバックアップまたは移動する。

`make install` は Arch Linux ではシステム全体の更新（`pacman -Syu`）も行う。通常実行では確認プロンプトを表示する。

### 既存環境の更新

```sh
cd ~/config
git pull --ff-only

make plan
make link
make check
```

パッケージ定義を変更した場合は `make install`、mise の定義を変更した場合は `make setup` も実行する。通常の更新で毎回 `make fclean` を実行する必要はない。

### ホスト別プロファイル

| PROFILE        | 動作                                          |
| -------------- | --------------------------------------------- |
| `auto`（既定） | OS とホスト名から自動選択                     |
| `default`      | ホスト固有設定を追加しない                    |
| `thinkpad`     | Arch Linux の ThinkPad 固有設定を明示的に追加 |

```sh
make show PROFILE=thinkpad
make plan PROFILE=thinkpad
make link PROFILE=thinkpad
make check PROFILE=thinkpad
```

リンク操作・検査では同じ PROFILE を指定する。`thinkpad` の自動判定に使うホスト名は Makefile の `THINKPAD_HOSTNAME` で管理する。

## コマンド一覧

| コマンド             | 用途                                           | 備考                         |
| -------------------- | ---------------------------------------------- | ---------------------------- |
| `make` / `make show` | OS、ホスト、プロファイル、Stow 対象を表示      | 変更なし                     |
| `make help`          | コマンド一覧を表示                             | 変更なし                     |
| `make install`       | OS 別パッケージの導入                          | Arch ではシステム更新も実行  |
| `make plan`          | Stow の操作を事前確認                          | dry-run                      |
| `make link`          | 設定ファイルのリンクを配置                     | HOME にリンクを作成          |
| `make setup`         | mise と開発ツールを導入                        | 外部ダウンロードあり         |
| `make check`         | パッケージ・リンク・構文・実行時依存関係を検査 | 現在は Arch 専用             |
| `make unlink`        | 選択したプロファイルのリンクを解除             | パッケージは削除しない       |
| `make fclean`        | `make unlink` の互換エイリアス                 | 全ディレクトリの削除ではない |

## ディレクトリ構成

```text
config/
├── Makefile                         # OS・ホスト別の Stow 対象と操作窓口
├── README.md                        # この保守ガイド
├── pkg/
│   ├── package.pacman.txt           # Arch 公式パッケージ
│   ├── package.apt.txt              # Ubuntu 用（必要に応じて用意）
│   ├── package.aur.txt              # AUR 候補（現在は自動導入なし）
│   └── Brewfile                     # macOS 用
├── scripts/
│   ├── packages.sh                  # ENGINE: OS 別インストール処理
│   ├── check.sh                     # ENGINE: 共通の検査・集計処理
│   ├── lib/
│   │   └── common.sh                # ENGINE: 共通関数・マニフェスト解析
│   ├── checks/
│   │   └── arch.sh                  # EDIT HERE: Arch 固有の追加検査
│   └── ci/
│       └── bootstrap.sh             # ENGINE: 分離版の CI 実行処理
├── .github/workflows/
│   └── bootstrap-test.yml           # CI の起動条件・テスト環境
├── mise/.config/mise/config.toml     # 言語・開発環境の定義
├── systemd/.config/systemd/user/     # Linux ユーザーサービス
├── bin/bin/                         # 個人用コマンド・スクリプト
├── thinkpad/                        # ThinkPad 固有の設定
└── i3/, polybar/, nvim/, zsh/, ...   # アプリ別の Stow パッケージ
```

`EDIT HERE` は日常的に編集する定義部分、`ENGINE` は仕組み自体を変更するときだけ編集する実行ロジックを示す。

## 変更時に編集するファイル

この表を最初に参照すること。

| やりたいこと                         | 編集するファイル                                                   | 追加作業                       |
| ------------------------------------ | ------------------------------------------------------------------ | ------------------------------ |
| Arch の公式パッケージを追加・除外    | `pkg/package.pacman.txt`                                           | `make install && make check`   |
| AUR パッケージを記録                 | `pkg/package.aur.txt`                                              | 別途インストール・検証         |
| Ubuntu / macOS のパッケージを変更    | `pkg/package.apt.txt` / `pkg/Brewfile`                             | 対象 OS で確認                 |
| 既存アプリの設定を変更               | アプリのディレクトリ内の設定ファイル                               | 必要に応じて reload / restart  |
| 新しいアプリの設定を管理             | 新規 Stow ディレクトリ、`Makefile` のグループ                      | `make plan && make link`       |
| 新しい個人用コマンドを追加           | `bin/bin/`                                                         | 実行権限・PATH・依存関係を確認 |
| ホスト固有設定を変更                 | `thinkpad/`、`Makefile` のプロファイル定義                         | 対応 PROFILE で確認            |
| systemd ユーザーサービスを追加       | `systemd/.config/systemd/user/`                                    | daemon-reload・起動確認        |
| Python / Node.js / Go などを変更     | `mise/.config/mise/config.toml`                                    | `make setup`                   |
| コマンド・フォント・追加機能を検査   | `scripts/checks/arch.sh`                                           | `make check`                   |
| CI の実行時刻・環境を変更            | `.github/workflows/bootstrap-test.yml`                             | Actions で確認                 |
| CI の実行工程を変更                  | 使用中の Workflow（分離版では `scripts/ci/bootstrap.sh`）          | Actions で確認                 |
| 検査エンジン・インストール方式を変更 | `scripts/check.sh`、`scripts/packages.sh`、`scripts/lib/common.sh` | 共通処理の改修時のみ           |

## パッケージの追加・削除

### 公式パッケージを追加する

`pkg/package.pacman.txt` を編集する。1 行に 1 パッケージ名を記述する。

```text
# Optional additions
btop             # System monitor
# zoxide         # Directory navigation (disabled)
# eza            # Modern ls (disabled)
```

空行、行頭の `#` コメント、行末コメントが利用できる。重複行は共通処理で除去される。

```sh
make install
make check
```

`make install` と `make check` は同じマニフェストを参照するため、パッケージのインストール有無だけを検査する場合は `check.sh` や GitHub Actions を変更する必要はない。

コマンドそのものの動作確認が必要な場合のみ、`scripts/checks/arch.sh` に追加検査を書く。

### パッケージを除外する

```text
# btop
```

コメントアウトすると、次回の自動導入・パッケージ検査対象から外れる。すでにインストール済みのパッケージは自動削除されない。不要になった場合は依存関係を確認してから手動で削除する。

追加検査を定義していた場合は、`REQUIRED_COMMANDS` や `run_platform_checks()` の該当項目も無効化する。パッケージと追加検査の有効・無効は自動連動しない。

### AUR パッケージ

`pkg/package.aur.txt` は現在の `make install` / `make check` では処理されない。AUR ヘルパー等で別途導入する。AUR のパッケージを公式用リストへ混在させない。

## 設定ファイルの追加・変更

### 既存アプリの設定を変更する

例：Polybar の設定を変更する。

```sh
nvim polybar/.config/polybar/config.ini
make check
```

すでに Stow のリンクが存在する場合、ファイル内容の変更は実環境にも反映される。アプリによって reload / restart が必要になる。

### 新しいアプリを Stow 管理に追加する

例：Arch Linux に Yazi を追加する。

1. `pkg/package.pacman.txt` に `yazi` を追加する。
2. `yazi/.config/yazi/` に設定ファイルを作成する。
3. Makefile の `ARCH_LINUX` グループに `yazi` を追加する。

```text
yazi/
└── .config/
    └── yazi/
        ├── yazi.toml
        ├── theme.toml
        └── keymap.toml
```

Makefile の編集対象は先頭の `EDIT HERE` セクション。

```makefile
COMMON = git zsh nvim
ADDITIONAL = lazygit tmux alacritty ranger mise bin
UBUNTU = regolith3 libskk
ARCH_LINUX = x i3 polybar picom rofi conky libskk dunst greenclip systemd yazi
MAC_OS = yabai skhd sketchybar
```

| グループ     | 用途                          |
| ------------ | ----------------------------- |
| `COMMON`     | 全対応 OS で使用する基本設定  |
| `ADDITIONAL` | 全対応 OS で使用する追加設定  |
| `ARCH_LINUX` | Arch 固有の設定               |
| `UBUNTU`     | Ubuntu 固有の設定             |
| `MAC_OS`     | macOS 固有の設定              |
| `THINKPAD`   | Arch 上の ThinkPad 固有の設定 |

`ADDITIONAL` に追加してもアプリ自体が全 OS へインストールされるわけではない。各 OS のパッケージ定義も必要に応じて変更する。

```sh
make install
make plan
make link
make check
```

Stow 対象のリンクは自動検査されるため、リンクのチェック項目を個別に追加する必要はない。

### Stow 管理から除外する

既存リンクを解除してから Makefile のグループから削除する。例（リポジトリのルートで実行）：

```sh
stow --dir="$PWD" --target="$HOME" --delete --verbose yazi
```

その後、Makefile の `yazi` を除外し、不要なら設定ディレクトリやパッケージ定義も整理する。先にディレクトリを削除するとリンク切れが発生することがある。

### 個人用スクリプトを追加する

```sh
nvim bin/bin/example.sh
chmod +x bin/bin/example.sh
make plan
make link
make check
```

通常は `~/bin/example.sh` にリンクされる。スクリプトが使う外部コマンドは必要に応じてパッケージリストに追加する。

### systemd ユーザーサービスを追加する

`systemd/.config/systemd/user/example.service` に定義を置く。

```sh
make plan
make link
systemctl --user daemon-reload
systemctl --user cat example.service
systemctl --user start example.service
systemctl --user status example.service
journalctl --user -u example.service -b
```

常時起動させるサービスのみ、適切な `[Install]` 設定とセッション管理を確認してから `enable` する。X11 セッションに依存するサービスは `DISPLAY`、`XAUTHORITY` やログアウト時の停止処理も考慮する。

## 開発環境の変更

開発ランタイムと初期構築タスクは `mise/.config/mise/config.toml` で管理する。

- `[tools]`：Python、Node.js、Go、Deno、Bun、Yarn など。
- `[tasks.*]`：初期構築時に実行するタスク。
- `[tasks.common].depends`：`make setup` で実行する共通タスク。

```toml
[tools]
python = "3.11"
node = "lts"
```

```sh
make setup
make check
```

新規タスクは 2 回以上実行しても成功するようにする。既存ディレクトリへの `git clone` や対話入力が必要なインストーラーに注意する。`latest` や `lts` は将来異なるバージョンを解決するため、必要に応じてロックファイルや固定バージョンの管理を検討する。

OS に依存する Python ライブラリ（例：`python-i3ipc`）は pacman で管理し、プロジェクト開発用の Python 環境とは分離する。

## 検査項目の追加・変更

### 自動で検査されるもの

| 項目                       | 検査対象・情報源                                                                 |
| -------------------------- | -------------------------------------------------------------------------------- |
| インストール済みパッケージ | `pkg/package.pacman.txt` にある全パッケージ                                      |
| Stow リンク                | Makefile が選択した全 Stow パッケージ                                            |
| シェル構文                 | `bin/`、`scripts/`、`zsh/` 内の対象ファイル（Git 管理中または未追跡・非 ignore） |

Stow の検査は一時ディレクトリに期待するリンクを生成し、実際の HOME にあるリンク先と比較する。HOME の設定を変更しない。

現在の構文検査は拡張子 `.sh`、`.zsh` と一部の Zsh 設定ファイルが対象。拡張子のないスクリプト、全 TOML・Lua ファイルなどを自動検査するわけではない。

### 追加検査を定義する

編集先は `scripts/checks/arch.sh`。共通エンジンの `scripts/check.sh` は通常変更しない。

**コマンドの存在確認** — `REQUIRED_COMMANDS` に追記。

```bash
REQUIRED_COMMANDS=(
    # Existing commands ...
    btop
    # yazi
)
```

**フォントの存在確認** — `REQUIRED_FONTS` に追記。

```bash
REQUIRED_FONTS=(
    'Hack Nerd Font'
    'JetBrainsMono Nerd Font'
    'Noto Sans CJK JP'
)
```

**アプリの追加機能・依存関係・構文確認** — `run_platform_checks()` の既存の処理へ `check` を追加する。

```bash
# Append inside run_platform_checks()
check 'btop version' btop --version
# check 'Yazi version' yazi --version
```

`check "説明" コマンド 引数...` の形式で記述する。終了コード 0 なら PASS、それ以外なら FAIL。コメントアウトで検査を無効化できる。

`make check` は終了コード 0（全成功）、1（検査失敗）、2（不正な呼び出し・未対応 OS など、検査スクリプト側のエラー）を返す設計。Make 自体の終了コードは別になる場合がある。

長時間起動する GUI アプリや破壊的なコマンドはここで実行しない。検査は可能な限り非対話・読み取り専用にする。

## GitHub Actions

[Bootstrap Test](https://github.com/syamaguc/config/actions/workflows/bootstrap-test.yml) は、Arch Linux の Docker コンテナ内で一般ユーザーによる環境構築を検証する。

### 実行条件

- main への push
- Pull Request
- 手動実行（workflow_dispatch）
- 毎週月曜日 09:00 JST（`0 0 * * 1`、UTC）

### テスト内容

```text
Clean Arch Linux container
  └─ Create non-root test user
       └─ Clone the Git bundle under ~/config
            ├─ Round 1: install → link → setup → check
            └─ Round 2: install → link → setup → check
```

Git bundle を利用し、GitHub Actions が checkout した変更をテストする。2 回目の構築では、再実行しても既存環境が壊れないことを確認する。

### CI を変更する場合

`.github/workflows/bootstrap-test.yml` でトリガー、cron、Docker イメージ、タイムアウトを管理する。

現在の Workflow はコンテナ内の処理を YAML に直接記述している。`scripts/ci/bootstrap.sh` も存在するが、分離版 Workflow に切り替えるまでは呼び出されない。

分離版に切り替えた後は、以下の環境変数とスクリプトの `steps` 配列を使って管理する。

| 設定                | 意味                                                       |
| ------------------- | ---------------------------------------------------------- |
| `ARCH_IMAGE`        | テスト対象のコンテナイメージ（例：`archlinux:base-devel`） |
| `BOOTSTRAP_ROUNDS`  | 環境構築を繰り返す回数（既定 2）                           |
| `BOOTSTRAP_PROFILE` | テストするプロファイル（既定 `default`）                   |
| `timeout-minutes`   | ジョブの最大実行時間                                       |

分離版 `scripts/ci/bootstrap.sh` の工程定義：

```bash
steps=(
    install
    link
    setup
    check
    # check-desktop  # 将来、Makefile に実装したら有効化
    # lint           # 将来、Makefile に実装したら有効化
)
```

分離版スクリプトを利用するには、Workflow 側から対象コミット SHA（`BOOTSTRAP_COMMIT`）、必要な環境変数、Git bundle を渡す必要がある。スクリプトは指定された使い捨て Docker コンテナ内専用であり、実機上で直接実行しない。

通常のパッケージ追加・設定変更では、Workflow も CI スクリプトも変更不要。

### CI の限界

現時点ではインストール、Stow、構文、基本的な依存関係と再実行を検証する。実際の X11 セッション、i3 の restart、Conky / Polybar の描画、systemd ユーザーサービスの稼働、実機固有の機能は未検証。Arch のローリングリリースや mise の可変バージョンを使うため、完全なバージョン再現を保証するものでもない。

## 変更時の作業フロー

```sh
cd ~/config
git switch -c feat/add-btop

# パッケージ・設定・追加検査などを編集する

make plan
make install    # パッケージ定義を変更した場合
make link       # Stow 対象を変更した場合
make setup      # mise の定義を変更した場合
make check

git status --short
git diff
git add -p       # 新規ファイルは別途 git add <path>
git diff --cached
git commit -m "feat: add btop"
git push -u origin feat/add-btop
```

Pull Request を作成し、Bootstrap Test の両ラウンドが成功してから main にマージする。新規アプリの機能や GUI は必要に応じて実機でも確認する。

## トラブルシューティング

| 症状                        | 最初に確認すること                                                                               |
| --------------------------- | ------------------------------------------------------------------------------------------------ |
| `Missing package`           | `pkg/package.pacman.txt` と `make install` の結果                                                |
| `command not found`         | パッケージ名、実行コマンド名、PATH                                                               |
| Stow conflict               | `make plan`、既存ファイル、`make show` の Stow 対象                                              |
| `Missing or incorrect link` | `make link` とプロファイルの一致、対象ファイルの存在                                             |
| i3 configuration error      | `i3 -C -c ~/.config/i3/config`                                                                   |
| mise installation error     | `~/.local/bin/mise doctor` と `mise/config.toml` の実際の定義（`mise/.config/mise/config.toml`） |
| systemd service not found   | `~/.config/systemd/user/`、`systemctl --user daemon-reload`                                      |
| 初回は成功、2 回目で失敗    | 既存ディレクトリへの clone、再作成処理、対話入力                                                 |
| 実機では成功、CI では失敗   | 手動導入済みの依存関係、ホスト名、HOME 固定パス、GUI / systemd への依存                          |

CI の FAIL を解消するためだけに必要なチェックをコメントアウトしない。原因となるパッケージや設定、実行環境を修正する。

## 保守ルール

- パッケージ定義とインストール検査の情報源は共通化する。
- Stow 対象は Makefile のグループで管理し、リンク検査を重複記述しない。
- 変更の頻度が高い定義部分には `EDIT HERE`、共通処理には `ENGINE` を付ける。
- 新規パッケージ、設定、チェックを除外する場合は、関連する有効設定も確認する。
- OS 固有のコマンドは対応 OS に限定し、HOME の絶対パスをハードコードしない。
- セットアップは非対話環境でも実行でき、繰り返し実行しても成功するようにする。
- 認証情報、秘密鍵、個人辞書、履歴、キャッシュ、実行時状態は公開 Git リポジトリに含めない。
- `make check` は検査専用とし、インストール・システム更新・設定の変更を行わない。
- Arch Linux の部分アップグレードは避ける。重要な変更前にはバックアップを用意する。
- CI の PASS は実機での完全な動作保証ではない。セッション依存・ハードウェア依存の動作は実機で確認する。

## Tools

- [balenaEtcher](https://etcher.balena.io/)
- [ArchWiki](https://wiki.archlinux.org/)
- [GNU Stow](https://www.gnu.org/software/stow/)
- [mise](https://mise.jdx.dev/)
