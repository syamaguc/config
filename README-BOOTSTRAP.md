# Bootstrap / Update / CI — Arch Linux・macOS

現行リポジトリの初期構築・更新・CI の運用手順。概要は [README.md](README.md)。

## 新規PC

### Arch Linux

OS の初期設定、ユーザー、ネットワーク、sudo が構成済みであること。一般ユーザーで実行する。

```sh
sudo pacman -Syu --needed git make curl sudo
# 新しいPCでのみ
git clone https://github.com/syamaguc/config.git ~/config
cd ~/config
make bootstrap
```

ThinkPad の場合は自動判定、または `make bootstrap PROFILE=thinkpad`。

Arch の Fcitx5/SKK 設定は `bootstrap` で対象4ファイルがすべて未作成の場合に限り初期化する。既存環境では `make status-fcitx5` と `make apply-fcitx5` を明示実行する（[手順](fcitx5/README.md)）。`update` は設定を上書きしない。

### macOS

Xcode Command Line Tools と Homebrew を公式手順で導入済みであること。会社の端末では管理者のセキュリティ方針に従う。SIP や Gatekeeper は変更しない。

```sh
xcode-select -p
brew --version
# 新しいPCでのみ
git clone https://github.com/syamaguc/config.git ~/config
cd ~/config
make install-alacritty
# Finder から起動を確認し、必要な許可は組織の方針に従う
make bootstrap
```

Alacritty は Homebrew を使わず公式 GitHub の stable DMG を導入する（Python 3 が必要）。`make upgrade-alacritty` は Terminal.app から実行し、Alacritty を終了しておく。GitHub API の SHA-256 digest を検証し、欠落・不一致なら停止する。これは独立した署名や公証の検証ではない。Gatekeeper・SIP は変更せず、quarantine を保持または設定する。既存設定は変更しない。既存アプリの更新時は同じ場所の隠しバックアップディレクトリに旧版を保持し、CLI は `~/.local/bin/alacritty` にリンクする。Homebrew 管理の残骸や競合リンクがある場合は停止する。実機では `make check` で Alacritty を必須とし、隔離 CI のみ省略する。Firefox は通常の Applications に存在すれば既存インストールを尊重し、存在しなければ Brewfile から導入する（既存 Firefox の更新はアプリ側で管理）。

新規環境でも GUI サービス、SIP、アクセシビリティ、AquaSKK、システム設定の変更は自動で行わない。Neovim の LazyVim プラグインは初回起動時に導入される。必要なら `:Lazy restore` を実行する。CI は Neovim の実行ファイル、provider、必要ランタイム、Lua/JSON 構文まで検査する。`make test-nvim` は任意のネットワーク診断（CI 対象外）。Copilot 等の認証は手動。

Firefox の UI は両 OS 共通の `make list-firefox` / `make apply-firefox FIREFOX_PROFILE=...` で明示適用する（[個別の導入手順](firefox/README.md)）。Mac 実機で Maccy の設定を適用する場合は `make apply-maccy`（旧 `make macos-desktop` も利用可能）。どちらも bootstrap/update では実行しない。Karabiner のルール有効化・ログイン時起動・アクセシビリティ権限・OS ショートカットの競合解除は手動。

## 既存PC

```sh
cd ~/config
git pull --ff-only
make plan-update
make update
```

`make update` はリンクの競合を先に調べ、成功した場合だけパッケージ導入・再リンク・mise 本体更新・ランタイム導入/更新・検査を順番に行う。Stow や設定ファイルに競合があれば停止する。全体のトランザクションや自動ロールバックはないので、途中で失敗した場合はエラーの工程を解決して再実行する。

- Arch の `make install` / `make update` は `pacman -Syu --needed`（システム全体の更新を含む）。CI 以外では確認あり。Arch の partial upgrade は行わない。公式更新後に paru（未導入・起動不能なら AUR から makepkg で構築）と必須 AUR の不足分を導入する。
- AUR は第三者のビルド定義を使用する。実機では PKGBUILD 等を確認して承認する。隔離 CI のみ非対話・レビュー省略とする。AUR の現在のビルド定義や配布元に依存し、固定・監査済みではない。
- `make install-optional` は公式更新・必須 AUR 導入後に任意 AUR を追加する。`make upgrade-packages` は必須 AUR と導入済みの任意 AUR を更新する。未登録の AUR は対象外。通常版 i3lock を導入しない。
- macOS は `brew bundle install --no-upgrade` で未導入パッケージを追加する。既存の Brew パッケージの更新は `make upgrade-packages` で明示する。
- mise は公式インストーラーを一時ディレクトリに展開し、新しいバイナリの `--version` が成功した後だけ置換する。旧バイナリは `~/.local/bin/mise.bak` に保存。必要なら `make mise-update MISE_VERSION=v2026.12.6` のように固定可能。パッケージ管理の symlink は上書きしない。
- `mise upgrade --no-prune` は指定バージョン範囲内を更新し、旧ランタイムの自動削除を避ける。`latest` / `lts` は固定ではないため完全な再現性を保証しない。
- TPM、Zsh plugins、pynvim は不足分を導入する。既存のプラグインや LazyVim のロックを自動で一括更新しない。
- OS 設定、Git の pull/commit/push、サービス起動、秘密情報の移行は別作業。

### 設定のみ変更したい場合

```sh
make plan-update
make relink
make check
```

### 注意: Stow の旧ディレクトリ折り畳みリンク

新規リンクは `--no-folding`。`--adopt`、`--override` は使用しない。グローバル・作業ディレクトリの `.stowrc` を無効化し、既定ルールと各パッケージ固有の `.stow-local-ignore` を使用する。lazygit の state、Zsh キャッシュと旧プラグインディレクトリ等を除外する。

従来のディレクトリ単位 symlink を使っている環境では、設定ディレクトリ内にユーザーが生成した状態ファイルが実際には repo 内にある場合がある。初回 `make relink` の前に `~/.config` と repo 内の必要なユーザーデータ（SKK 辞書、lazygit state、Zsh プラグイン等）をバックアップし、必要なら本来のローカル保存場所にコピーする。除外した既存の symlink を自動移行・強制削除しない。`make plan-update` の出力を確認すること。

削除する Stow パッケージやプロファイルは、定義やディレクトリを消す前に明示的に unlink する。例: `make unlink PROFILE=thinkpad` → `make link PROFILE=default`。repo 移動・削除済みパッケージ・他の Stow ルートへのリンクを自動で掃除しない。独立した Make の同時実行は避ける。

Arch Linux と macOS 以外は構築・変更コマンドの対象外。XDG_CONFIG_HOME は現在の Stow 構成に合わせて `$HOME/.config` を前提とする。異なる場合は先に手動移行する。

## コマンド一覧

| Command | Role |
| --- | --- |
| `make show` | OS・arch・profile・Stow 対象 |
| `make bootstrap` | 初回構築の一括処理 |
| `make update` | 既存環境の更新の一括処理 |
| `make install` | OS パッケージ導入（Arch は -Syu + 必須 AUR） |
| `make install-optional` | Arch の任意 AUR 導入（公式更新を含む） |
| `make upgrade-packages` | OS パッケージの明示的更新 |
| `make plan` / `make plan-update` | Stow dry run |
| `make link` / `make relink` | Link / restow（事前検査付き） |
| `make setup` | mise・ランタイム・Zsh plugins・TPM・pynvim |
| `make mise-update` | mise 本体の安全な更新 |
| `make runtime-upgrade` | 管理ランタイムの更新 |
| `make check` | パッケージ、リンク、ランタイム、構文、smoke |
| `make test-contract` | オフライン、モックによる制御フロー試験（Python/Bash/Make） |
| `make test` | 実ツールを利用する共通の静的・smoke test |
| `make test-nvim` | 任意の隔離 Neovim プラグイン診断（CI 対象外） |
| `make apply-maccy` | Mac 実機で Maccy の設定を明示適用（旧 macos-desktop は別名） |
| `make install-alacritty` / `make upgrade-alacritty` | Mac 実機で公式 DMG を導入・更新（明示実行のみ） |
| `make list-firefox` | Firefox プロファイル一覧 |
| `make apply-firefox FIREFOX_PROFILE=...` | Firefox CSS の適用 |
| `make status-firefox FIREFOX_PROFILE=...` | Firefox CSS の状態確認 |
| `make uninstall-firefox FIREFOX_PROFILE=...` | Firefox CSS の解除・バックアップ復元 |
| `make unlink` / `make fclean` | 選択プロファイルのリンク解除のみ |

`make check` は静的テスト用 PyYAML を uv キャッシュに導入する場合がある。`make test-nvim` は別の HOME、XDG、コピー設定を使用し、プラグインをダウンロードする。実際のユーザー辞書や Lazy ロックは変更しない。Neovim の各実行は独立したプロセスグループで管理し、終了後に残った子プロセスを停止してから一時ディレクトリを削除する。削除は最大10回試行し、最終的な失敗を無視しない。

## GitHub Actions

既存の `Bootstrap Test` ワークフローで、変更内容を判定して Quick CI と Full CI を切り替える。ジョブの条件によってスキップするため、ワークフロー全体は省略せず既存のチェック名を維持する。

| Event / 変更内容 | Quick CI | Full CI |
| --- | --- | --- |
| PR / main push: Markdown のみ | 判定のみ | — |
| PR: アプリ設定・個人用スクリプト・単体テスト | 実行 | — |
| PR: 構築・依存関係・CI の重要な変更 | 実行 | 実行 |
| main push: コード変更 | 実行 | — |
| 毎週月曜09:00 JST / workflow_dispatch | 実行 | 実行 |

重要な変更: `Makefile`、`pkg/`、`mise/`、`scripts/`（`scripts/tests/` を除く）、`.github/`、`fcitx5/manage.py`、Stow ignore ファイル、`.gitmodules`。PR はブランチの差分全体を判定し、削除・リネームも対象とする。比較不能時は PR で両方、main push で Quick を実行する。

PR のマージ時に Full CI が二重実行されないよう、main push では Quick CI のみ実行する。重要な変更を main に直接 push したときは、必要に応じて Actions → Bootstrap Test → Run workflow から全検査を明示実行する。Quick CI と変更判定を必須チェックにする場合は、GitHub のブランチ保護設定を別途確認する。

- Quick CI は Bash 構文を検査する。変更が `scripts/ci/changes.py` の QUICK_PATHS に登録された範囲に収まれば、該当するテストの和集合を実行する。例として IDE と gci の修正では両方をテストし、actionlint や WM テストは省く。未登録の変更が混ざる場合は従来の Quick 全体を実行する。Full CI では Stow を実環境側で検証する。
- `codex/.codex/AGENTS.md` など Markdown のみの変更は判定ジョブだけを残す。判定ロジックの確認は `python3 scripts/tests/ci-policy-test.py`。
- Full CI: Quick CI 成功後に、Arch Linux Desktop・ThinkPad のクリーン Docker コンテナ（`archlinux:base-devel`、一般ユーザー）と macOS ARM64（`macos-26` hosted runner）で全体検証。
macOS Intel は当面 CI 対象外（ARM64 に集中）。

Mac は GitHub の既存 VM イメージを使うので OS パッケージが完全に未導入の環境ではない。dotfiles・mise・テスト用 HOME を新規作成する。brew/cask は一時 runner の実 HOME に導入する。Intel の再検証が必要になったら macOS matrix に Intel runner を追加する。実機の OS 27.2 と完全に同じ環境ではない。

### 各OSでの実際の検査工程

- `make bootstrap`（パッケージ導入・リンク・ランタイム・検査）
- `.gitconfig` のリンクを意図的に消す → `make update` → 復旧を検査
- 競合する実ファイルを作成 → dry run が失敗し、内容が維持されることを検査
- `make relink` → 追加・削除、再リンク、無関係なファイルの保存（Stow fixture）
- Arch ThinkPad 追加プロファイルと解除、Mac では不正な ThinkPad profile を拒否
- `make unlink` / `make link`、最後に `make check`
- Arch は必須 AUR を実際に導入し、pacman DB とコマンドを検査（ロック画面の動作は実機確認）
- Neovim は実行ファイル、provider、必要ランタイムと設定構文を検査。プラグイン取得、lock 一致、Denops/SKK の実動作は任意診断・実機確認に分離
- テスト中に追跡対象・未追跡ファイルが増減または変更されていないことを `git status --porcelain --untracked-files=all` で確認

### 手動確認（CI では保証しない）

- Alacritty / Ghostty の実表示、Nerd Font glyph、tmux OSC 52 クリップボード、Yazi の画像表示（SSH / tmux 経由を含む）。Ghostty は通常のパッケージ管理で導入し、`make check` では GUI を起動せず設定を `+validate-config` で確認する。
- Neovim の日本語変換・LSP 補完・Mason 各言語サーバー・Copilot 認証・実際の UI。
- Arch の X11 / i3 / Polybar / Picom / Rofi / Conky / systemd user service / 音声・Bluetooth。
- macOS の Accessibility・SIP に依存する yabai 操作、skhd hotkey、SketchyBar 描画/クリック、AquaSKK、音声切替。
- GUI ソフトの起動・OS アップデート後の互換性・実機のユーザーデータ・会社端末の権限。

CI はこれらを無理に起動せず SKIP として明示する。Alacritty の導入は隔離 CI では行わず、インストーラーのオフラインテストを実行する。`STRICT_DESKTOP=1` は隔離 CI でも Alacritty を必須にするが、GUI の全機能をテストするものではない。外部のパッケージや latest ランタイム、GitHub API / ネットワークの変化で CI が失敗する可能性がある。失敗を握り潰す `continue-on-error` は使っていない。

## 保守

パッケージは `pkg/`、Stow グループは Makefile 冒頭、機能検査は `scripts/checks/common.sh` と `arch.sh` / `macos.sh`、smoke test は `scripts/tests/` に追加する。CI の工程は `scripts/ci/scenario.sh` に集約。個々のアプリ追加のたびに GitHub Actions の処理をコピーしない。
