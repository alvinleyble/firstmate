#!/usr/bin/env bash
# Shared "is this commit's content already in that branch?" landing proof.
#
# ONE owner for the content test that fm-teardown.sh (before it discards a
# worktree) and fm-fleet-sync.sh (before it deletes a local branch whose remote
# branch is gone) both rely on. The caller picks the target ref and refreshes it;
# this file only judges.

# fm_content_landed_in_ref <repo> <ref> <commit>: 3-way merges <ref> with <commit>.
# When <commit> introduces nothing <ref> does not already contain, the merged tree
# equals <ref>'s tree, which holds for merge-commit, squash, and rebase merges
# alike. This isolates branch-only changes, so unrelated commits <ref> gained past
# the merge-base do not count as "added". Returns non-zero when inconclusive (no
# such ref, a merge conflict, or a Git error), so the caller keeps the work rather
# than guesses.
# CONTENT_LANDED_PROOF_ERROR names a merge-tree option or execution failure
# separately from a conflict or differing tree; it is empty otherwise.
fm_content_landed_in_ref() {
  local repo=$1 ref=$2 commit=$3 ref_tree merged_tree merge_status
  CONTENT_LANDED_PROOF_ERROR=
  ref_tree=$(git -C "$repo" rev-parse --quiet --verify "$ref^{tree}" 2>/dev/null) || return 1
  [ -n "$ref_tree" ] || return 1
  merged_tree=$(git -C "$repo" merge-tree --write-tree "$ref" "$commit" 2>/dev/null) || {
    merge_status=$?
    # Read by the sourcing script.
    # shellcheck disable=SC2034
    case "$merge_status" in
      1) ;; # Git completed the merge and found conflicts.
      129) CONTENT_LANDED_PROOF_ERROR='git merge-tree --write-tree was rejected (Git 2.38 or newer required)' ;;
      *) CONTENT_LANDED_PROOF_ERROR="git merge-tree --write-tree failed (Git exit $merge_status)" ;;
    esac
    return 1
  }
  merged_tree=$(printf '%s\n' "$merged_tree" | head -1)
  [ "$merged_tree" = "$ref_tree" ]
}
