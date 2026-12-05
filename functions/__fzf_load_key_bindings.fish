# fzf のキーバインド（Ctrl-R / Ctrl-T / Alt-C など）を読み込む
#
# - 呼び出し元: functions/fish_user_key_bindings.fish（fish がキーバインド初期化後に自動で呼ぶ）
# - fzf 公式の key-bindings.fish は、中で `fzf_key_bindings` という関数を定義して
#   末尾で自分自身を呼ぶ。この関数を同名（fzf_key_bindings）にすると、source した瞬間に
#   自分自身が再定義されて紛らわしいので、別名（__fzf_load_key_bindings）にしている
function __fzf_load_key_bindings --description 'Load fzf key bindings if installed'
    # fzf の公式インストール先（よくある）
    set -l candidates \
        "$HOME/.fzf/shell/key-bindings.fish" \
        "/usr/share/fzf/key-bindings.fish" \
        "/usr/local/share/fzf/key-bindings.fish"

    for f in $candidates
        if test -r $f
            source $f
            return 0
        end
    end

    # 見つからない場合は何もしない（起動時エラー回避）
    return 0
end
