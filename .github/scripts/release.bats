#!/usr/bin/env bats
# Tests for the scripts used by .github/workflows/release.yml.

CHANGELOG_RELEASE="${BATS_TEST_DIRNAME}/changelog-release.sh"
RELEASE_NOTES="${BATS_TEST_DIRNAME}/release-notes.sh"
URL=https://github.com/o/r

setup() {
  cd "$BATS_TEST_TMPDIR"
  printf '%s\n' '# Changelog' '' '## [Unreleased]' '' '- New.' '' '## [0.1.0]' '' '- Old.' '' \
    "[Unreleased]: $URL/compare/v0.1.0...HEAD" \
    "[0.1.0]: $URL/releases/tag/v0.1.0" >CHANGELOG.md
}

commit() { git -c user.name=t -c user.email=t@example.com -c commit.gpgsign=false commit -q --allow-empty -m "$1"; }

# Repository with v0.1.0, a direct commit, a squash-merged PR and v0.2.0.
mk_repo() {
  git init -q .
  commit 'initial'
  git -c tag.gpgsign=false tag v0.1.0
  commit 'chore(changelog): release v0.1.0'
  commit $'fix: direct\n\nBody text.'
  commit 'feat: squashed (#7)'
  git -c tag.gpgsign=false tag v0.2.0
}

@test "changelog: adds the version heading and both links" {
  run bash "$CHANGELOG_RELEASE" v0.2.0 CHANGELOG.md
  [ "$status" -eq 0 ]
  printf '%s\n' '# Changelog' '' '## [Unreleased]' '' '## [0.2.0]' '' '- New.' '' '## [0.1.0]' '' '- Old.' '' \
    "[Unreleased]: $URL/compare/v0.2.0...HEAD" \
    "[0.2.0]: $URL/compare/v0.1.0...v0.2.0" \
    "[0.1.0]: $URL/releases/tag/v0.1.0" >expected
  diff expected CHANGELOG.md
}

@test "changelog: a second run changes nothing" {
  bash "$CHANGELOG_RELEASE" v0.2.0 CHANGELOG.md
  cp CHANGELOG.md once
  bash "$CHANGELOG_RELEASE" v0.2.0 CHANGELOG.md
  diff once CHANGELOG.md
}

@test "changelog: a bad tag or missing anchor fails without touching the file" {
  cp CHANGELOG.md before
  run bash "$CHANGELOG_RELEASE" 'v1|x' CHANGELOG.md
  [ "$status" -ne 0 ]
  diff before CHANGELOG.md
  sed -i '/^\[Unreleased\]:/d' CHANGELOG.md
  cp CHANGELOG.md before
  run bash "$CHANGELOG_RELEASE" v0.2.0 CHANGELOG.md
  [ "$status" -ne 0 ]
  diff before CHANGELOG.md
}

@test "notes: direct commits follow the pull requests, squashed ones are not repeated" {
  mk_repo
  sha=$(git rev-parse v0.2.0~1)
  printf '%s\n' "## What's Changed" "* feat: squashed by @a in $URL/pull/7" '' '' '**Full Changelog**: x' >notes
  bash "$RELEASE_NOTES" v0.1.0 v0.2.0 "$URL" <notes >actual
  printf '%s\n' "## What's Changed" "* feat: squashed by @a in $URL/pull/7" \
    "* fix: direct in $URL/commit/$sha" '' '' '**Full Changelog**: x' >expected
  diff expected actual
}

@test "notes: a release without pull requests gets its own What's Changed" {
  mk_repo
  run bash "$RELEASE_NOTES" v0.1.0 v0.2.0 "$URL" <<<'**Full Changelog**: x'
  [ "$status" -eq 0 ]
  [ "${lines[0]}" = "## What's Changed" ]
  [ "${lines[1]}" = "* fix: direct in $URL/commit/$(git rev-parse v0.2.0~1)" ]
  [[ "${lines[2]}" == "* feat: squashed (#7) in "* ]]
  [ "${lines[3]}" = '**Full Changelog**: x' ]
}
