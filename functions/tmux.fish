function tmux --description 'tmux with auto-attaching'
    # 注意: この関数自身が `tmux` という名前なので、`type -q tmux` は本体が無くても
    # 常に true になる。外部コマンドだけを見る `command -q` を使うこと
    if not command -q tmux
        return 1
    end

    set -l n (count $argv)
    if test $n -gt 0
        command tmux $argv
    else if command tmux has-session 2>/dev/null
        command tmux attach
    else
        command tmux -2
    end
end
