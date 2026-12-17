# Add `approved_carriers` to `Bls::Partner::Order`

## Goal

A client can pass `approved_carriers:` (an array of carrier-name strings)
when building a `Bls::Partner::Order`, and `create!` sends it to the
Partner API as `approved_carriers` in the request body. When the client
passes nothing, the attribute is `nil` and the key is left out of the
request body, so the order is not restricted to any carriers. An empty
array is left out the same way.

The upstream API documents the field as "Array of Approved Carriers
(strings) or Approved Carriers (null)": "A subset of all available
carriers for a certain zip, which can be used to process the order. If
none of the passed in approved carriers are available, an error will be
returned."

## Acceptance criteria

This gem has one test level: unit specs per resource, under `spec/`.
The specs below go in `spec/partner/resources/order_spec.rb`, inside the
existing `describe "#create!"` group, where the other request-body
examples live.

### Unit (resource spec)

1. `#create!`, when approved carriers are given: the POST request sent
   to the Partner API carries `approved_carriers` with exactly the
   strings given.
   - Assert on the outgoing request, not on `request_body`: build the
     request with `build_stubbed_post`
     (`spec/support/helpers/api_helper.rb:51`), call `create!`, and
     compare the `approved_carriers` value parsed from the request's
     body with a literal array.
   - Construct the order directly, passing the carriers to the
     constructor: `Bls::Partner::Order.new(recipient: ..., menu: ...,
     approved_carriers: [...])`, with the recipient and the menu built
     from their factories (`build(:recipient)`, `build(:menu)`) and
     nothing else set. This is how the `skip_temperature_check` example
     in the same file builds its order (`order_spec.rb:139-141`).
   - Do not use `build(:order, approved_carriers: [...])`. The `:order`
     factory has no `initialize_with`, so FactoryBot calls `Order.new`
     with no arguments and assigns each attribute afterwards; a
     constructor-only keyword never sees the value and the body carries
     `nil`.
   - Use two literal carrier names (for example `"FEDEX"` and `"UPS"`),
     written out in both the setup and the expectation.
   - Order is not the behavior under test, but the gem passes the array
     through untouched, so `eq` on the literal array is acceptable here.
2. `#request_body`, when no approved carriers are given: the body does
   not have the `approved_carriers` key.
   - One `expect`, on the key: `not_to have_key(:approved_carriers)`,
     rather than `result[:approved_carriers]`, which is `nil` whether
     the key is there or not.
   - The example's description names the behavior ("does not restrict
     the carriers"), not what the API is assumed to read into a value.
   - Build the order with `build(:order)`, no overrides.
3. `#request_body`, when the approved carriers are empty: the body does
   not have the `approved_carriers` key.
   - Same single `expect` and the same description as criterion 2.
   - Construct the order directly, with `approved_carriers: []`, as in
     criterion 1. The `:order` factory cannot set a constructor keyword,
     so `build(:order, approved_carriers: [])` would pass without the
     empty array ever reaching the order.

### Check

4. `CHANGELOG.md` has an entry for the new attribute under
   `[Unreleased]`. From the repository root:

   ```sh
   grep -n "approved_carriers" CHANGELOG.md
   ```

   It prints nothing today. Afterwards it prints at least one line, and
   its line number is lower than the one
   `grep -n "## \[0.2.0\]" CHANGELOG.md` prints.

Rules for the specs, from the team's RSpec guidelines and the user's
standing preference:

- One `expect` per example; four phases separated by blank lines; no
  `let` or `before`.
- Context names start with "when" and name the situation ("when approved
  carriers are given", "when no approved carriers are given").
- Do not copy these habits from the surrounding examples: asserting a
  class (`order_spec.rb:99`), building the expected value from the code
  under test (`order_spec.rb:39`, `70-72`), contexts without "when"
  (`order_spec.rb:23`, `51`, `102`, `134`).

## Order of work

1. [x] Criterion 1: finish the `#create!` example. The example (commit
   `bf38bb9`) and the `approved_carriers` keyword, reader and
   `request_body` key in `Bls::Partner::Order` (commit `e8827cc`) are
   already on the branch and stay as they are, apart from one line:
   change the example's setup from `build(:order, approved_carriers:
   [...])` to direct construction, as criterion 1 now describes. Its
   request stub, its single `expect` and its literal carrier names do
   not change. Then see it pass. If it still fails, the `Order` code is
   what to look at, not the expectation.
2. [x] Criterion 2: write the `#request_body` example for the default.
   It may already pass once item 1 is built; confirm it fails against
   `main` (key absent) before relying on it.
3. [x] Criterion 4: run the check and see it print nothing, then add the
   `CHANGELOG.md` entry under `[Unreleased]` → `### Added`.
4. [x] Criteria 2 and 3, after the review on the pull request (#55):
   change the default example to assert the key is absent, add the
   empty-array example, see both fail, then leave the key out of
   `request_body` when there are no carriers.

## Approach

- `lib/bls/partner/resources/order.rb`
  - Add `approved_carriers` to the existing `attr_reader` line (line 13).
  - Add `approved_carriers: nil` to the `initialize` keywords (line 15)
    and assign `@approved_carriers`, exactly as `skip_temperature_check`
    and `skip_address_check` are handled. Keep the bare `super` as it is.
  - Merge a protected `carrier_restriction` method into the hash in
    `request_body`. It returns `{ approved_carriers: approved_carriers }`
    when there are carriers, and `{}` when `approved_carriers` is blank
    (`nil` or `[]`). No `compact` on the body: it would also drop
    `callback_url` and `callback_headers`, which are sent as `null`
    today. The value itself is passed through untouched.
- `spec/partner/resources/order_spec.rb`: the three new examples.
- `CHANGELOG.md`: one bullet under `[Unreleased]` → `### Added`, saying
  that `Bls::Partner::Order` accepts `approved_carriers:` (an array of
  carrier names, `nil` by default) and sends it in the create request
  body when carriers are given.

Nothing else travels with this change:

- `lib/bls/partner/testing/fake.rb`: `Fake::Order#initialize(*)` already
  accepts any arguments.
- `README.md`: its Usage section is empty; no resource is documented.
- `sig/bls-core.rbs`: declares `VERSION` only.
- `spec/factories.rb`, the fixtures, the JSON schema, `lib/bls/version.rb`.
  The `:order` factory stays without `initialize_with`, so it cannot set
  a constructor keyword; specs that need one construct the order
  directly.
- No new dependency and no generated files.

Size limits: `Order` is about 110 lines and `request_body` 11 lines
before this change, both already over the Sandi Metz limits (100 and 5).
This change adds about ten lines to the class and none to the method.
The human approved that as an exception for this change (see **Open
questions**); do not split or extract anything to get under the limits.

Other code rules that apply: no modifier-form `if`, no `&.`, no
comments.

## Verification

- `bundle exec rake`, from the repository root. This is the only thing
  CI runs (`.circleci/config.yml`); the `Rakefile` default task is
  `spec` then `rubocop`.
- One file while working:
  `bundle exec rspec spec/partner/resources/order_spec.rb`, from the
  repository root.
- Baseline on `main` before this plan: 137 examples, 0 failures.
- RuboCop: `.rubocop.yml` sets `AllCops.Include` so that the rake task
  inspects one file only, the `Rakefile`. Running
  `bundle exec rubocop lib/bls/partner/resources/order.rb spec/partner/resources/order_spec.rb`
  reports 21 offences that exist today (mostly `Layout/HashAlignment`
  in the spec). The new lines must add none; leave the existing ones.
- The project has no type checker, no formatter check, and no build or
  documentation step. Nothing CI runs is unavailable locally.

## Interfaces and compatibility

- **Public API of the gem**: `Bls::Partner::Order.new` gains an optional
  `approved_carriers:` keyword and the instance an `approved_carriers`
  reader. Additive; existing callers are unaffected.
- **Request to the Partner API**: an order carries the key
  `approved_carriers` only when the client passes carriers. When the
  client passes nothing, or an empty array, the key is absent, as it is
  today, so existing requests do not change.
- Like the `skip_*` options, the keyword also lands in the OpenStruct
  table through the bare `super`, so it appears in `to_h`.
- Versioning: no version bump in this PR. The changelog entry goes under
  `[Unreleased]`. An unmerged release branch (`rl-release-0-3-0`) turns
  `[Unreleased]` into 0.3.0; if it merges first, rebase and make sure
  the entry is still under `[Unreleased]`.

## Edge cases

- No carriers passed: `nil`, and the key is left out (criterion 2).
- An explicitly passed empty array is left out too (criterion 3). The
  API could read `[]` as "none of the passed in approved carriers are
  available" and fail the order.
- Assigning after construction (`order.approved_carriers = [...]`) does
  not change what the reader returns or what is sent; the value is set
  through the constructor only, as with `skip_temperature_check`.
  Deliberately left (see **Out of scope**).
- `build(:order, approved_carriers: [...])` is the same assignment after
  construction, so the factory cannot set the value either, just as
  `build(:order, skip_temperature_check: true)` is ignored today.
  Deliberately left (see **Out of scope**).
- The API rejecting the carriers ("none of the passed in approved
  carriers are available") arrives as a failed response and raises the
  existing `OrderNotCreatedError`, already covered at
  `order_spec.rb:102-132`. No new criterion.

## Out of scope

- Validating or coercing the value (non-arrays, unknown carrier names).
  The API is left to reject bad input.
- The `@request_body ||=` memoisation in `Order#request_body`.
- Making `approved_carriers` settable after construction.
- Adding `initialize_with` to the `:order` factory so that it can pass
  constructor keywords. It changes how every spec that builds an order
  constructs it, and is a separate concern.
- Replacing the bare `super` in `Order#initialize`, or extracting a
  serializer for `Order`.
- Fixing the existing RuboCop offences in the two files.
- `Bls::Core::Fulfillment`, which has its own `carrier` and
  `preferred_carrier` attributes.

## Open questions

Decisions the human made on the proposal:

1. Default: "set it to null by default". Read, and confirmed by the
   go-ahead on the revised proposal, as: the keyword defaults to `nil`,
   the body sends `null`, and an explicitly passed `[]` is sent as `[]`.
   This replaced the original request's "empty by default".
2. The client passes it the same way as `skip_temperature_check`: a
   constructor keyword with an `attr_reader`.
3. No prerequisite refactor; the class and method stay over the size
   limits as an approved exception for this change.
4. No validation.
5. The `request_body` memoisation is out of scope.
6. Planned against `main`. The unmerged `rl-replace-serializers-with-ams`
   branch rewrites much of `spec/partner/resources/order_spec.rb` and
   touches `order.rb` lines 97-105; whichever merges second rebases. The
   `order.rb` edits do not overlap.

Revised after the implementer stopped (plan commit `bface2c`, work
stopped at `e8827cc`):

- What was wrong: criterion 1 said to build the order with
  `build(:order, approved_carriers: [...])`. The `:order` factory assigns
  attributes after `Order.new`, and this plan makes the value
  constructor-only, so the example could never pass: the request carried
  `"approved_carriers": null`.
- What changed: criterion 1's setup (direct construction), the wording of
  **Order of work** item 1, a note under **Approach**, one more entry
  each under **Edge cases** and **Out of scope**. No criterion changed
  in what it asserts, and the `Order` code already built stays.
- The human's decision: construct the order directly in the example, as
  the `skip_temperature_check` example does. Adding `initialize_with` to
  the factory, and dropping the `attr_reader` in favor of the OpenStruct
  value, were both offered and not taken.

Revised after the review on the pull request (#55):

- What changed: the default. The review asked for `approved_carriers`
  to be sent only when there are carriers to send, and for the key to
  be left out for both `nil` and `[]`: `null` was never checked against
  the live API, an empty array may fail the order, and a gem shouldn't
  add a key to every request when it has nothing to say.
- The human's decision: accepted. This replaces decision 1 above
  ("set it to null by default") as far as the request body goes; the
  keyword still defaults to `nil`. Criterion 2 now asserts the key is
  absent, criterion 3 is new (the empty array), and the changelog check
  became criterion 4.

Still open, not blocking the build:

- No URL for the upstream documentation page was supplied; the wording
  under **Goal** comes from a screenshot. The pull request description
  should link the page, since reviewers ask for a source when a change
  states what the API expects.
