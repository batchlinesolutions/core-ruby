# Document the release process

## Goal

`README.md` has a `## Releasing` section that describes how this gem is
really released, end to end: the versioning rule, the release pull request,
the `vx.y.z` tag on `main`, and the fact that no GitHub release is made. The
false "`rake release` pushes to rubygems.org" text is gone, the gemspec no
longer carries a placeholder `allowed_push_host`, and `rake release` no
longer exists, so nothing can push the gem to rubygems.org by accident.

## Acceptance criteria

The repository has RSpec, but nothing tests the README, the gemspec or the
Rakefile, and the human chose checks over a first spec for them (see **Open
questions**). Every criterion is a **check**. Run each from the repository
root. Each command only reads the working copy.

### check

- **C1. The Rakefile defines no `release` task, and still defines `build`
  and `install`.**
  `bundle exec rake -T | grep -c '^rake release'` prints `0` (today `1`),
  and `bundle exec rake -T | grep -cE '^rake (build|install) '` prints `2`
  (today `2`; a guard).
- **C2. The gemspec has no `allowed_push_host`.**
  `ruby -e 'abort("still set") if Gem::Specification.load("bls-core.gemspec").metadata.key?("allowed_push_host")'`
  exits 0 (today it aborts with `still set`).
- **C3. The gemspec still validates.**
  `ruby -e 'Gem::Specification.load("bls-core.gemspec").validate'` exits 0.
  It passes today; this is a guard that must stay green, not a red check.
- **C4. The README has a Releasing section.**
  `grep -c '^## Releasing' README.md` prints `1` (today `0`).
- **C5. The README no longer says the gem is pushed to rubygems.org, and no
  longer tells anyone to run `rake release`.**
  `grep -c 'rubygems.org' README.md` prints `0` (today `1`), and
  `grep -c 'rake release' README.md` prints `0` (today `1`).
- **C6. The Releasing section states the versioning rule for a 0.x gem.**
  `grep -c 'minor for breaking changes' README.md` prints `1` (today `0`).
  Read-through: it says that while below 1.0 a release is a minor one for
  breaking changes and additions and a patch one for fixes, and that from
  1.0 the gem follows Semantic Versioning.
- **C7. The Releasing section lists what a release pull request contains.**
  `grep -c 'Gemfile.lock' README.md` prints `1` (today `0`), and
  `grep -c '\[Unreleased\]' README.md` prints at least `1` (today `0`).
  Read-through: it names all five steps, in this order: bump `Bls::VERSION`
  in `lib/bls/version.rb`; add a `## [x.y.z] - YYYY-MM-DD` heading with the
  release date to `CHANGELOG.md`, above the entries being released; leave an
  empty `## [Unreleased]` section at the top; run `bundle install` so
  `Gemfile.lock` carries the new version; title the pull request
  `Release x.y.z`. It does not link to
  `.github/PULL_REQUEST_TEMPLATE/release.md`.
- **C8. The Releasing section says who creates the tag, and how.**
  `grep -c 'git tag' README.md` prints `1` (today `0`), and
  `grep -c 'git push origin' README.md` prints `1` (today `0`).
  Read-through: after the release pull request merges, its author tags the
  merge commit on an up-to-date `main` with `git tag vx.y.z` and pushes the
  tag with `git push origin vx.y.z`.
- **C9. The Releasing section says no GitHub release is created.**
  `grep -ci 'github release' README.md` prints `1` (today `0`).
  Read-through: it says no GitHub release is made and that the dated
  `CHANGELOG.md` section is the release note.
- **C10. The Development section keeps its install sentence.**
  `grep -c 'bundle exec rake install' README.md` prints `1` (today `1`; a
  guard).
- **C11. The README says nothing about how clients consume the gem in the
  new section.** Read-through only: the Releasing section describes what a
  contributor to this repository does. It does not mention gobble, pinning,
  `tag:` or `ref:`.

## Order of work

1. [x] Run C1 and C2 and see them fail, and C3 pass. Then, for C1, remove
   Bundler's `release` task in the `Rakefile`; for C2, delete the
   `allowed_push_host` line from `bls-core.gemspec`. Both go in the same
   step: deleting the gemspec line while `rake release` still exists would
   make that task push to rubygems.org. Run C1, C2 and C3 again.
2. [x] Run C4 to C9 and see them fail, and C10 pass. Then, for C5 and C10,
   cut the release sentence out of the README's Development section,
   keeping the `bundle exec rake install` sentence; for C4 and C6 to C9 and
   C11, add the `## Releasing` section after Development and before
   Testing. Run C4 to C11 again.
3. [x] Run everything under **Verification**, and all eleven checks once
   more.

## Approach

- **`Rakefile`** (C1). `require "bundler/gem_tasks"` on line 3 is what
  defines `build`, `install` and `release`. Keep it, and remove the
  `release` task after it, so `rake build` and `rake install` keep working.
  Clearing only the top-level `release` task is enough for C1; Bundler's
  `release:guard_clean`, `release:source_control_push` and
  `release:rubygem_push` have no description and are not listed by
  `rake -T`. Whether to clear those three as well is the implementer's call:
  clear them if it can be done in a line or two that RuboCop accepts, since
  `release:rubygem_push` is the one that pushes. Add a one-line comment
  saying why the task is removed and pointing at the README's Releasing
  section. The file has no comments today, so keep it to that one.
- **`bls-core.gemspec`** (C2, C3). Delete line 17,
  `spec.metadata["allowed_push_host"] = "TODO: Set to your gem server 'https://example.com'"`,
  and the blank line that would otherwise double up with the one after it.
  Touch nothing else in the file.
- **`README.md`** (C4 to C11).
  - Development section, lines 49-53: the paragraph becomes the single
    sentence "To install this gem onto your local machine, run
    `bundle exec rake install`." Everything from "To release a new version"
    to the rubygems.org link goes.
  - New `## Releasing` section between Development and Testing, in this
    order: the versioning rule (C6); the release pull request and its five
    steps (C7); the tag (C8); the GitHub release statement (C9). A numbered
    or bulleted list for the five steps and a fenced block for the two Git
    commands are fine.
  - Follow the README's existing style: `##` headings, prose wrapped under
    80 columns, file names and commands in backticks.
  - Use `vx.y.z` and `x.y.z` as the placeholders, lowercase, as the request
    and the changelog headings do.
- Nothing else travels with this change: no `CHANGELOG.md` entry (see
  **Open questions**), no change to `lib/bls/version.rb`, `Gemfile.lock` or
  the pull request templates. No generated file is affected, and there is
  no new dependency.

Facts the wording rests on, so the implementer need not find them again:

- Both existing tags, `v0.1.0` and `v0.2.0`, are lightweight tags on `main`
  commits. Bundler's `rake release` makes annotated tags, so neither was
  made by it.
- The repository has no GitHub releases, and `bls-core` is not listed on
  rubygems.org.
- With no `allowed_push_host`, Bundler 2.3.17's `rake release` pushes to
  rubygems.org by default. That is why C1 and C2 land together.
- `CHANGELOG.md` headings read `## [Unreleased]` and
  `## [0.2.0] - 2026-11-23`.
- PR #53 "Release 0.3.0" is the example release pull request: it changes
  `CHANGELOG.md`, `Gemfile.lock` and `lib/bls/version.rb` only. Do not link
  it from the README.

## Verification

All from the repository root.

- `bundle exec rake`: runs `spec`, then `rubocop`. This is the one command
  CircleCI runs (`.circleci/config.yml`, after
  `gem install bundler -v 2.3.17` and `bundle install`). It passes on
  `main` today. It also proves the edited `Rakefile` still loads.
- One spec file while working: `bundle exec rspec spec/<file>_spec.rb`. Not
  expected to be needed; this plan adds and changes no spec.
- The eleven checks under **Acceptance criteria**.
- Hound runs RuboCop 1.22.1 on the pull request (`.hound.yml`). It cannot
  be run locally; `bundle exec rake rubocop` is the nearest equivalent. If
  it does not inspect the `Rakefile`, also run
  `bundle exec rubocop Rakefile bls-core.gemspec`.
- The project has no type checker, no formatter check, no documentation
  build and no changeset check.

## Interfaces and compatibility

- `bundle exec rake release` stops existing. It is a contributor command,
  not part of the gem's API, and it could not have succeeded: its push host
  was the placeholder string. Nobody is known to depend on it; the two
  existing tags were made by hand.
- The `allowed_push_host` metadata key leaves the gemspec. Nothing reads it
  except RubyGems and Bundler when pushing.
- Clients of the gem see no change, so there is no version bump and no
  changelog entry.

## Edge cases

- **Deleting the gemspec line without removing the task** would turn
  `rake release` into a push to rubygems.org. Handled by item 1 doing both
  together, and by C1.
- **`rake build` and `rake install` must survive** removing the task.
  Handled by C1's second command and C10's sentence staying true.
- **A manual `gem push pkg/bls-core-x.y.z.gem`** would now go to
  rubygems.org, with no `allowed_push_host` to refuse it. That is a
  deliberate act, not an accident; left as is (see **Out of scope**).
- **A dead link**: `.github/PULL_REQUEST_TEMPLATE/release.md` exists only
  on PR #56's branch. Handled by C7: the README states the steps itself.
- **A claim about clients**: handled by C11.

## Out of scope

- The adjacent defects found while exploring. The human asked for a GitHub
  issue for them, separate from this pull request:
  - `changelog_uri` in `bls-core.gemspec` is
    `https://github.com/batchlinesolutions/core-ruby//CHANGELOG.mdy`
    (double slash, `.mdy`);
  - `homepage` in `bls-core.gemspec` is `https://batchline.solutions.com`,
    while the author emails use `batchline.solutions`;
  - `.gitignore` still ignores `/intelligent_foods-*.gem`, the gem's old
    name;
  - the `Gemfile` comment still names `intelligent-foods-ruby.gemspec`;
  - the README's Installation section (`bundle add bls-core`,
    `gem install bls-core`) only works for a gem published on rubygems.org,
    which this one is not.
- The pull request templates, and anything else PR #56 changes.
- A guard against a manual `gem push`.
- Publishing the gem to any host, creating GitHub releases, and automating
  the tag.
- How clients consume the gem.

## Open questions

Decisions the human made on the proposal ("go ahead with the leans, create
a new Github issue documenting the adjacent defects"). Each lean below was
accepted as written; none is a guess of the planner's that still needs an
answer.

1. **Who tags, and how**: the release pull request's author tags the merge
   commit on `main` by hand and pushes the tag. Not `rake release`.
2. **GitHub release**: none is made; the dated changelog section is the
   release note.
3. **`allowed_push_host`**: there is no gem host. The line is deleted and
   the `release` rake task removed.
4. **One pull request**, not two: the README text and the gemspec value
   answer the same question.
5. **The release pull request's steps are stated in the README**, with no
   link to the release template, which is not on `main`.
6. **Adjacent defects stay out of this pull request** and go in a GitHub
   issue. The planner does not write to GitHub, so its report hands the
   human the issue's title and body to create.
7. **Checks, not specs**: no spec is added for the README, the gemspec or
   the Rakefile.
8. **No changelog entry.**

One judgment call left to the implementer: whether to clear Bundler's three
undescribed `release:*` helper tasks along with `release` (see
**Approach**).
