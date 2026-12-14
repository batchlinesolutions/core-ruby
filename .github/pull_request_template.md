## Checklist Before A PR is Raised
Before raising a PR, you need to check and see if your PR:

- [ ] Meets issue expectations for functionality and implementation (Read the issue cards properly)

- [ ] Has the appropriate test coverage [Reference](https://github.com/gobble/guides/tree/master/code_review#test-quality)

- [ ] Has no trailing whitespaces or typos. You can check out the [style guide](https://github.com/gobble/guides/tree/master/style)

- [ ] Has proper indentations.

- [ ] Lists any change a client of the gem would notice under `## [Unreleased]` in `CHANGELOG.md`.

Refer to the Guides for more information and ensure that your code meets
the requirements stated there.


## Bumping the Gem Version

Do not bump the version in a feature PR.
Releases follow the
[Releasing](https://github.com/batchlinesolutions/core-ruby/blob/main/README.md#releasing)
section of the README.
Raise a separate release PR once the changes are merged, using the
[release template](https://github.com/batchlinesolutions/core-ruby/blob/main/.github/PULL_REQUEST_TEMPLATE/release.md)
(add `?template=release.md` to the URL of the page where you open the PR).


## Raising a PR

When you're absolutely sure that your code satisfies all the checklist points
above, please delete the checklists and this paragraph.
Raise a PR using the following template as your PR description:

```
PR Title(this should not be more than 50 characters)

This is a paragraph describing the circumstances that lead to this
commit being needed. You can think of it like the beginning of the
body of an email. It's about the "Why" and the intentions behind why we
needed to made this change. Keep this section wrapped at 72 characters.

This change addresses the need by:
* List the highlights of the changes made

Resolves #github-issue-number
```
