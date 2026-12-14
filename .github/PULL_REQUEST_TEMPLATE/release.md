## Checklist Before A Release PR is Raised
The release process is described in the
[Releasing](https://github.com/batchlinesolutions/core-ruby/blob/main/README.md#releasing)
section of the README. This checklist covers the pull request part of it.

Before raising a release PR
(see [#53](https://github.com/batchlinesolutions/core-ruby/pull/53) for an example),
you need to check and see if your PR:

- [ ] Bumps `Bls::VERSION` in `lib/bls/version.rb`. While below 1.0: minor for
  breaking changes and additions, patch for fixes. From 1.0, follow
  [Semantic Versioning](https://semver.org): major for breaking changes.

- [ ] Adds a `## [x.y.z] - YYYY-MM-DD` heading with the release date to `CHANGELOG.md`,
  above the entries being released.

- [ ] Leaves an empty `## [Unreleased]` section at the top of `CHANGELOG.md` for future changes.

- [ ] Updates `Gemfile.lock` to the new gem version by running `bundle install`.

- [ ] Is titled `Release x.y.z` and explains in its description why the
  release is a major, minor or patch one.

Once the PR has merged, tag the merge commit as `vx.y.z` and push the tag,
as the README describes.
