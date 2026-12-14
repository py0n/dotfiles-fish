# ============================================================
# ~/.config/fish/config.fish  (fish 4.3.3)
#
# 方針:
# - config.fish はログイン/非ログイン問わず読み込まれる
# - 対話シェル専用の設定は `status --is-interactive` で切り分ける
# - 起動を重くする外部コマンド（anyenv init / dircolors / ps 等）は
#   可能ならキャッシュ化・条件付き実行にする
#
# ------------------------------------------------------------
# 依存関係（この config.fish が前提にしているもの）
# ------------------------------------------------------------
# [fish]
#   - fish 3.5+ (組み込みの `path` コマンドを使用。現環境は 4.3.3)
#
# [外部コマンド] 無くても起動はエラーにならない
#   （すべて command -q / type -q / test -x でガード済み。
#     多くは該当設定がスキップされるだけで、fzf / anyenv は警告を表示する）
#   - uname    : WSL 判定。無ければスキップ         (macOS 標準)
#   - ln       : extra/rc の symlink 作成。無ければスキップ (macOS 標準)
#   - ssh-agent: reset_ssh_auth_sock の呼び出し条件。無ければ ssh-agent 管理をスキップ
#   - git      : プロンプトの VCS 表示 (__fish_git_prompt が fish 側でガード)
#   - vim/nvim : EDITOR（nvim を優先）
#   - nextword : NEXTWORD_DATA_PATH の設定条件      (任意)
#   - dircolors: LS_COLORS のキャッシュ生成         (GNU coreutils。macOS には無い)
#                無ければ案内は出さず黙ってスキップする（OS 依存の任意コマンドのため）
#   - anyenv   : ~/.anyenv/bin/anyenv。各 env (goenv 等) の初期化
#                (全 OS で ~/.anyenv に置く前提。PATH は下の fish_add_path で追加)
#   - fzf      : 実体は ~/.fzf/bin (全 OS で ~/.fzf に置く前提。PATH は下で追加)
#                FZF_DEFAULT_OPTS の設定もここで行う
#                (fzf が使えない / ~/.anyenv が無い場合は、起動時にインストール案内を表示する。
#                 fzf は ~/.fzf/bin/fzf が無くても、PATH 上にあれば警告しない
#                 fzf: https://github.com/junegunn/fzf
#                 anyenv: https://github.com/anyenv/anyenv)
#                キーバインド (Ctrl-R / Ctrl-T / Alt-C) は fish_user_key_bindings 経由で
#                ~/.fzf/shell/key-bindings.fish を読み込む（下の [自作関数] を参照）
#
# [自作関数] ~/.config/fish/functions/ に置く
#   - fish_user_key_bindings  : fish がキーバインド初期化後に自動で呼ぶ。fzf のキーバインドを読み込む
#                               (この config.fish からは呼ばない)
#   - __fzf_load_key_bindings : 上記から呼ばれ、fzf の key-bindings.fish を source する
#   - reset_ssh_auth_sock     : ssh-agent 管理
#                               (内部で ssh-agent / pgrep / ps / grep / awk / killall を使用)
#   - dircolors_refresh_cache : dircolors の結果をキャッシュ化
#   - anyenv_refresh_cache    : anyenv init の結果をキャッシュ化
#
# [ファイル / ディレクトリ]
#   - resources/informative_vcs.fish : プロンプト拡張（あれば source）
#   - extra/rc/*                     : ~/.<name> への symlink 元
#   - conf.d/10-theme.fish           : 色設定（fish が自動で読む。ここでは触らない）
#   - ~/.dir_colors                  : dircolors の入力（extra/rc/dir_colors への symlink）
#
# [環境変数]
#   - XDG_CONFIG_HOME / XDG_DATA_HOME / XDG_CACHE_HOME : 未設定ならデフォルトを使用
#   - SSH_AUTH_SOCK / SSH_CONNECTION                   : ssh-agent 判定に使用
#
# [キャッシュ] $XDG_CACHE_HOME (既定 ~/.cache) / fish /
#   - anyenv_init.fish : ~/.anyenv/envs より古ければ自動再生成
#   - dircolors.fish   : ~/.dir_colors より古ければ自動再生成
# ------------------------------------------------------------
# ============================================================


# ------------------------------------------------------------
# XDG Base Directory 対応
# ------------------------------------------------------------
# fish が参照する config / data ディレクトリを XDG_*_HOME に合わせる
# （XDG_*_HOME が未設定なら従来の ~/.config / ~/.local/share を使う）
set -g configdir ~/.config
set -q XDG_CONFIG_HOME; and set configdir $XDG_CONFIG_HOME

set -g userdatadir ~/.local/share
set -q XDG_DATA_HOME; and set userdatadir $XDG_DATA_HOME


# ------------------------------------------------------------
# WSL (Linux on Windows) 判定
# ------------------------------------------------------------
# WSL 環境では umask が期待と違うことがあるため明示指定
# - uname が無い環境では判定をスキップする（uname -a の実行も1回にまとめる）
if command -q uname
    set -l kernel (uname -a)
    if string match -q -r 'Linux' -- $kernel; and string match -q -r 'Microsoft|microsoft' -- $kernel
        umask 0022
    end
end


# ------------------------------------------------------------
# PATH（Linux / Windows / macOS 共通）
# ------------------------------------------------------------
# ~/.fzf と ~/.anyenv と ~/.cargo (rustup) は全 OS で同じ場所に置く前提なので明示的に追加する。
# - OS 固有のパス（/opt/homebrew/bin 等）はここに書かない
# - -g (global): ユニバーサル変数 fish_user_paths（fish_variables, git 管理外）に
#   書き込まず、起動のたびにこのファイルから設定する → 設定が git で再現できる
# - fish_add_path は存在しないディレクトリを自動で無視する
# - 既に PATH にある場合は重複追加されない（--move は付けない）
fish_add_path --global $HOME/.fzf/bin $HOME/.anyenv/bin $HOME/.cargo/bin


# interactive 以外はここで終了（スクリプト実行等を軽く）
status --is-interactive; or exit

# ============================================================
# interactive shell 用の環境設定
# ============================================================

# キャッシュ保存先（XDG_CACHE_HOME 優先）
# - dircolors / anyenv の初期化結果を保存して、普段は source だけで済ませる
set -l cachedir (set -q XDG_CACHE_HOME; and echo $XDG_CACHE_HOME; or echo "$HOME/.cache")


# --------------------------------------------------------
# fish 4.3+ 移行メモ（universal → global）
# --------------------------------------------------------
# fish 4.3 以降では fish_color_* / fish_pager_color_* / fish_key_bindings が
# universal ではなく global 変数として扱われる。
# upgrade 時に conf.d/fish_frozen_*.fish が生成されることがあるが、
# 現在はそれらを使わず（削除済みの想定）、必要ならここや conf.d 側で明示設定する。

# キーバインド（デフォルトを使う場合はコメントのままで良い）
# set --global fish_key_bindings fish_default_key_bindings


# --------------------------------------------------------
# EDITOR 設定
# --------------------------------------------------------
# vim / nvim があればそちらを優先
type -q vim;  and set -gx EDITOR vim
type -q nvim; and set -gx EDITOR nvim


# --------------------------------------------------------
# fzf 設定
# --------------------------------------------------------
# ANSI カラーを有効化
set --global --export FZF_DEFAULT_OPTS '--ansi'

# fzf が使えなければインストール方法を案内する（自動ではインストールしない）
# - ~/.fzf/bin/fzf が無くても、PATH 上に fzf があれば（Homebrew / apt 等）警告しない
# - ~/.fzf を git clone しただけで install 未実行の場合も bin/fzf が無いため、ここに該当する
if not test -x $HOME/.fzf/bin/fzf; and not command -q fzf
    echo "config.fish: fzf が見つかりません。" >&2
    echo "  https://github.com/junegunn/fzf からインストールしてください。" >&2
    echo "  (~/.fzf に clone した場合は ~/.fzf/install の実行も必要です)" >&2
end


# --------------------------------------------------------
# Go 環境変数の掃除
# --------------------------------------------------------
# shell 起動時に GOARCH / GOOS が残っているとビルド事故の原因になるため削除
set --erase GOARCH
set --erase GOOS


# --------------------------------------------------------
# ロケール
# --------------------------------------------------------
set --global --export LANG ja_JP.UTF-8


# --------------------------------------------------------
# ddc-nextword 用設定
# --------------------------------------------------------
# コマンドが存在する場合のみ環境変数を設定
type -q nextword; and set -gx NEXTWORD_DATA_PATH $HOME/.local/share/nextword-data-large


# ============================================================
# ssh-agent 管理（対話シェル）
# - SSH_AUTH_SOCK が有効なら何もしない（起動を軽くする）
# ============================================================
if not command -q ssh-agent
    # ssh-agent が無い環境（OpenSSH 未導入の最小構成など）では何もしない
else if set -q SSH_AUTH_SOCK; and test -S "$SSH_AUTH_SOCK"
    # OK
else
    # sock が無い/死んでる時だけ起動・修復
    reset_ssh_auth_sock
end


# ============================================================
# resources の読み込み（対話シェル）
# - resources は任意拡張（prompt など）を分離して置く場所
# - glob で全部 source すると増えるほど遅くなるので、必要なものだけ読む
# ============================================================
set -l resdir $configdir/fish/resources

# 必要なものだけ読み込む
if test -r "$resdir/informative_vcs.fish"
    source "$resdir/informative_vcs.fish"
end


# ============================================================
# extra/rc の展開（初回のみ）
# - ~/.config/fish/extra/rc/* を ~/.<name> に symlink する
# - 起動のたびに ln -sfn で上書きすると重い＆副作用が大きいので、
#   ここでは「無ければ作る」だけにしている
# - 内容を更新したいときは update_rc_links（手動）を使う
# ============================================================
# すでに存在するものは触らない（起動を軽くする）
# - ln が無い環境では何もしない
if command -q ln
    for f in $configdir/fish/extra/rc/*
        set -l name (path basename $f)
        set -l dst  "$HOME/.$name"
        if not test -e $dst
            command ln -s $f $dst
        end
    end
end


# ============================================================
# deno
# - インストール先を環境変数で固定（PATH 追加は別途）
# ============================================================
set -gx DENO_INSTALL $HOME/.deno


# ============================================================
# dircolors（キャッシュ）
# - dircolors の実行は遅いので、結果をキャッシュして普段は source だけにする
# - ~/.dir_colors を編集したら dircolors_refresh_cache を手動で実行して更新する
# ============================================================
# dircolors は GNU coreutils のコマンドで macOS には標準で無いため、
# 無い環境では（案内は出さず）黙ってスキップする
if command -q dircolors
    set -l dcache "$cachedir/fish/dircolors.fish"

    # キャッシュが無い、または ~/.dir_colors の方が新しければ自動で再生成
    # （test の -nt/-ot は組み込みなので fork せず、起動は遅くならない）
    if not test -r $dcache; or test ~/.dir_colors -nt $dcache
        dircolors_refresh_cache
    end
    test -r $dcache; and source $dcache
end


# ============================================================
# anyenv（init をキャッシュ）
# - anyenv init は起動時に重いので、結果をキャッシュして普段は source だけにする
# - env の追加/削除は ~/.anyenv/envs の mtime で検知し、自動で再生成する
# - anyenv 本体のアップデートや設定変更後は anyenv_refresh_cache を手動で実行する
# ============================================================
set -l acache "$cachedir/fish/anyenv_init.fish"

# anyenv 本体が入っている時だけ初期化する（未インストールでも毎回エラーにしない）
if test -x $HOME/.anyenv/bin/anyenv
    # キャッシュが無い、または env の追加/削除（~/.anyenv/envs の更新）より古ければ自動で再生成
    # → `anyenv install <env>` の後に anyenv_refresh_cache を手動実行する必要がなくなる
    if not test -r $acache; or test $acache -ot $HOME/.anyenv/envs
        anyenv_refresh_cache
    end
    test -r $acache; and source $acache
else
    # 自動ではインストールせず、案内だけ表示する
    echo "config.fish: ~/.anyenv/bin/anyenv が見つかりません。" >&2
    echo "  https://github.com/anyenv/anyenv からインストールしてください。" >&2
end


# ============================================================
# PATH の重複削除（外部コマンドを使わない）
# - anyenv 等が PATH を重ねて追加する環境向けの保険
# - 可能なら「重複の原因を直してこの処理自体を消す」のが最速
# ============================================================
set -l new_path
for p in $PATH
    if not contains -- $p $new_path
        set -a new_path $p
    end
end
set -gx PATH $new_path


# vim: foldmethod=marker
