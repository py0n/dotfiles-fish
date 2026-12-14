# Go 製のツールを go install で最新版に更新する
#
# - 1つ失敗しても残りは続け, 最後に失敗したものをまとめて表示する
# - 外した / 置き換えたもの (2026-12 時点):
#   - github.com/davecgh/go-spew/spew, github.com/k0kubun/pp
#       ライブラリでコマンドではないため go install できない
#   - golang.org/x/lint/golint            → 非推奨. staticcheck に置き換え
#   - github.com/nsf/gocode, rogpeppe/godef → 開発終了. gopls に置き換え
#   - github.com/monochromegane/the_platinum_searcher → 2018 年で更新停止
#   - github.com/motemen/{ghq,gore}       → github.com/x-motemen/ に移転
function update-gotools --description 'update tools of go (go install @latest)'
    if not type -q go
        echo "update-gotools: go が見つかりません" >&2
        return 1
    end

    set -l pkgs \
        github.com/Songmu/make2help/cmd/make2help \
        github.com/d4l3k/go-pry \
        github.com/jstemmer/gotags \
        github.com/x-motemen/ghq \
        github.com/x-motemen/gore/cmd/gore \
        golang.org/x/tools/gopls \
        golang.org/x/tools/cmd/... \
        honnef.co/go/tools/cmd/staticcheck

    set -l failed
    for p in $pkgs
        echo "==> go install $p@latest"
        go install $p@latest; or set -a failed $p
    end

    if set -q failed[1]
        echo "update-gotools: 失敗したもの:" >&2
        printf '  %s\n' $failed >&2
        return 1
    end
end
