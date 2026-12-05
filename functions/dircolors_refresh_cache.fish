# dircolors の結果を fish 用スクリプトとしてキャッシュする
#
# - dircolors は毎回実行すると遅いため、結果を $XDG_CACHE_HOME に保存する
# - 保存形式は fish で source できる `.fish` ファイル
# - ~/.dir_colors の変更は config.fish が更新時刻で検知して自動で呼ぶ
#   （手動で実行して更新することもできる）
#
# 処理内容:
#   1. `dircolors -c ~/.dir_colors` を実行（csh 形式: setenv VAR value）
#   2. 出力を fish の `set -gx VAR value` 形式に変換
#   3. $XDG_CACHE_HOME/fish/dircolors.fish に保存
#
# 実行例:
#   dircolors_refresh_cache
#     -> 次回以降の shell 起動では source だけで色設定が反映される
# NOTE:
#   起動のたびに無条件で呼ばないこと（dircolors の実行は遅い）。
#   config.fish は、キャッシュが無い / ~/.dir_colors より古いときだけ呼ぶ。
#   それ以外の起動時は、キャッシュされた dircolors.fish を source するだけにする。
#   失敗したとき（return 1）は従来のキャッシュを残す。
function dircolors_refresh_cache --description 'Refresh cached dircolors (fish)'
    # dircolors または ~/.dir_colors が無ければ何もしない
    if not command -q dircolors; or not test -f $HOME/.dir_colors
        return 0
    end

    # キャッシュ保存先（XDG_CACHE_HOME 優先）
    set -l cachedir (set -q XDG_CACHE_HOME; and echo $XDG_CACHE_HOME; or echo "$HOME/.cache")
    set -l cache "$cachedir/fish/dircolors.fish"
    command mkdir -p (path dirname $cache)

    # 一時ファイルに書き、成功したときだけ置き換える
    # （`> $cache` で直接書くと、途中で失敗したときに壊れた/空のキャッシュが残る。
    #   失敗時は従来のキャッシュを残す）
    set -l tmp (command mktemp "$cache.XXXXXX"); or return 1

    # dircolors -c は csh 形式 (setenv VAR value) を出力するため、
    # fish で source 可能な `set -gx VAR value` に変換して保存する
    dircolors -c $HOME/.dir_colors \
        | string replace -r '^setenv ([A-Z_]+) ' 'set -gx $1 ' \
        > $tmp
    # パイプラインの先頭（dircolors）の終了ステータスを直後に取得する
    set -l dircolors_status $pipestatus[1]

    if test $dircolors_status -eq 0; and test -s $tmp
        command mv -f $tmp $cache
    else
        command rm -f $tmp
        return 1
    end
end
