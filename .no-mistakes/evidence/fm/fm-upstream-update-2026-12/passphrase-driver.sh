R={run-worktree}; W=/tmp/nmrun
export GH_CONFIG_DIR=$W/ghcfg GH_TOKEN=lab-fake XDG_CACHE_HOME=/tmp/nmrun/cache
rm -rf $W/home; bash $R/bin/fm-lab-home.sh create $W/home >/dev/null
export FM_HOME=$W/home
cp $R/.tasks.toml $W/home/ 2>/dev/null; printf '## In flight\n\n## Queued\n\n## Done\n' > $W/home/data/backlog.md
D() { printf '%s' "$1" | sha256sum | cut -d' ' -f1; }
fresh() { rm -f $W/home/state/task-x1*; printf 'window=fm-task-x1\nworktree=%s/wt\nproject=%s/wt\nkind=ship\nmode=no-mistakes\n' $W $W > $W/home/state/task-x1.meta; bash $W/reset.sh "$1"; : > $W/forge.log; }
try() { echo; echo "### $1"; shift; echo "$ fm-pr-merge.sh task-x1 https://github.com/lab/demo/pull/7 $*"; "$R/bin/fm-pr-merge.sh" task-x1 https://github.com/lab/demo/pull/7 "$@" > $W/o 2>&1; rc=$?; tail -8 $W/o; echo "exit=$rc  forge PR state=$(jq -r '.prs["7"].state' $W/forge.json)  $(grep MERGED $W/forge.log || echo 'no merge request reached the forge')"; grep -qiE 'opensesame|'"$(D opensesame)" $W/o $W/forge.log && echo LEAK; return 0; }
CF=$W/home/config/merge-passphrases
printf '# base  digest\n* main sha256:%s\n' $(D opensesame) > $CF; echo "--- config/merge-passphrases"; cat $CF
fresh main; try "gated main, no passphrase"
fresh main; try "gated main, wrong passphrase" --passphrase wrongword
fresh main; try "gated main, attended override + admin, no passphrase" --attended-override -- --admin
fresh main; try "gated main, right passphrase" --passphrase opensesame
fresh dev; try "ungated base dev, no passphrase"
printf '* main not-a-digest\n' > $CF; fresh dev; try "malformed file refuses even an ungated base"
rm $CF; fresh main; try "no passphrase file: nothing gated"
