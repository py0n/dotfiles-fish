# ユーザー定義のキーバインド
#
# - fish は、標準のキーバインドを設定した後にこの関数を自動で呼ぶ
# - fzf のキーバインドはここから読み込む（fzf が無ければ何もしない）
# - fzf の公式インストーラーはこのファイルに `fzf_key_bindings` を書き足すことがあるが、
#   この構成では __fzf_load_key_bindings で読み込むため、書き足しは不要
function fish_user_key_bindings --description 'User key bindings (loads fzf)'
    __fzf_load_key_bindings
end
