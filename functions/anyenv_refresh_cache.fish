# anyenv init の出力を fish 用スクリプトとしてキャッシュする
#
# - `anyenv init` は起動時に実行すると非常に重いため、
#   実行結果をキャッシュして source だけで済ませるための関数
# - キャッシュは fish でそのまま source 可能な `.fish` ファイルとして保存する
# - env の追加/削除は config.fish が ~/.anyenv/envs の更新時刻で検知して自動で呼ぶ
# - anyenv 本体のアップデートや設定変更の後は「手動で」実行する想定
#
# 保存先:
#   $XDG_CACHE_HOME/fish/anyenv_init.fish
#   （XDG_CACHE_HOME 未定義時は ~/.cache/fish/anyenv_init.fish）
#
# 実行例:
#   anyenv_refresh_cache
#     -> 次回以降の shell 起動では source だけで anyenv が初期化される
#
# 注意:
#   起動のたびに無条件で呼ばないこと（`anyenv init` は重く、起動が大幅に遅くなる）。
#   config.fish は、キャッシュが無い / ~/.anyenv/envs より古いときだけ呼ぶ。
#   失敗したとき（return 1）は従来のキャッシュを残す。
function anyenv_refresh_cache --description 'Refresh cached anyenv init script'
    # キャッシュ保存先（XDG_CACHE_HOME 優先）
    set -l cachedir (set -q XDG_CACHE_HOME; and echo $XDG_CACHE_HOME; or echo "$HOME/.cache")
    set -l cache "$cachedir/fish/anyenv_init.fish"
    command mkdir -p (path dirname $cache)

    test -x $HOME/.anyenv/bin/anyenv; or return 1

    # 一時ファイルに書き、成功したときだけ置き換える
    # （`> $cache` で直接書くと、途中で失敗したときに壊れた/空のキャッシュが残り、
    #   次回起動でそれを source してしまう。失敗時は従来のキャッシュを残す）
    set -l tmp (command mktemp "$cache.XXXXXX"); or return 1
    if $HOME/.anyenv/bin/anyenv init - > $tmp; and test -s $tmp
        command mv -f $tmp $cache
    else
        command rm -f $tmp
        return 1
    end
end
