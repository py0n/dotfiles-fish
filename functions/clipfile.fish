# ファイルの内容をクリップボードにコピーする
#
# 使い方:
#   clipfile <filename>
#
# fish_clipboard_copy について:
#   - fish 本体に組み込まれている関数 (外部コマンドではない)
#   - 標準入力が端末でなければ, 標準入力の内容をコピーする (この関数はこちらの使い方)
#     (キーバインド Ctrl-X から呼ぶと, コマンドラインの選択部分または全体をコピーする)
#   - コピー方法は2段階:
#     1. OS のクリップボードコマンド (最初に見つかった1つだけを使う)
#        pbcopy (macOS) → wl-copy (Wayland, WAYLAND_DISPLAY 設定時)
#        → xsel / xclip (X11, DISPLAY 設定時) → clip.exe (WSL)
#     2. OSC 52 (base64 があり TERM != dumb のとき, 上記に加えて常に試す)
#        ターミナルにエスケープシーケンスを送り, 手元の PC のクリップボードに書き込ませる.
#        SSH 先やコンテナ内でも使える. tmux 内では client_tty に直接書き込むので
#        tmux 側の設定は不要
#
# 注意:
#   - DISPLAY / WAYLAND_DISPLAY の無いリモート環境では OSC 52 だけが頼りになる.
#     手元のターミナルが OSC 52 に対応し, 許可されている必要がある
#   - ターミナルによっては OSC 52 のデータの大きさに上限があり, 大きなファイルは
#     途中で切れたりコピーされなかったりする
#   - 標準出力が端末でないと OSC 52 は失敗する (例: `clipfile foo | less` は不可)
function clipfile --description 'Copy file contents to clipboard'
    if test (count $argv) -eq 0
        echo "usage: clipfile <filename>" >&2
        return 1
    end

    if not test -f $argv[1]
        echo "error: file '$argv[1]' not found" >&2
        return 1
    end

    fish_clipboard_copy < $argv[1]
end
