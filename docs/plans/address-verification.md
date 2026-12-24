# Add address verification to `Bls::Core::Address`

## Goal

A client of the gem can ask CORE whether an address is deliverable:
`Bls::Core::Address#verify!` POSTs the address to CORE's
`/api/address/validate` endpoint and returns an address built from the
response, and `#valid?` answers that response's `valid`. The test fake,
the CHANGELOG and the fixture kept from the old branch are in step with
it.

## Acceptance criteria

Stack: Ruby gem (Ruby 3.1.4, RSpec, FactoryBot), no Rails. The project
names its levels by directory: resource specs in `spec/core/resources/`,
fake specs in `spec/core/testing/fake/`.

### Resource spec: `spec/core/resources/address_spec.rb`

`describe "#verify!"`:

- **AC1** It posts to
  `https://core.batchlinesolutions.dev/api/address/validate`. Assert on
  the stubbed client: `have_received(:post).with(path: <that literal>,
  body: anything)`.
- **AC2** It sends the address's street, city, state and zip as the
  body. Build the address with exactly `street1`, `street2`, `city`,
  `state` and `zip` set in the example, and assert the `body:` passed to
  `post` equals the same five values written out as a literal hash
  (`path: anything`).
- **AC3** `context "when CORE finds the address valid"`: the verified
  address is valid (`expect(result).to be_valid`, response from
  `build_address_response(valid: true)`).
- **AC4** `context "when CORE finds the address invalid"`: the verified
  address is not valid (`build_address_response(valid: false)`).
- **AC5** `context "when the response is not successful"`: it raises
  `Bls::Core::AddressNotVerifiedError` (response from `error_response`
  with a 400). Assert the class only, never the message text.

`describe "#valid?"`:

- **AC6** `context "when the address has not been verified"`: it is not
  valid.

### Fake spec: new `spec/core/testing/fake/address_spec.rb`

- **AC7** `.new` assigns the given attributes (for example a `zip` set
  in the example is read back). This pins the keyword construction
  `Fake::Fulfillment.create` and consumers use today; it passes before
  the fake changes and must keep passing.
- **AC8** `#verify!` returns a valid address.
- **AC9** `context "when the address was built as invalid"` (built with
  `valid: false`): `#verify!` returns an address that is not valid.
- **AC10** `context "when Bls::Core is stubbed with the fake"`:
  `Bls::Core::AddressNotVerifiedError` is defined (same form as the two
  error examples in `spec/core/testing/fake/fulfillment_spec.rb`).

### Checks

- **AC11 (check)** The CHANGELOG lists the change under `[Unreleased]`.
  From the repository root:
  `awk '/^## \[Unreleased\]/{f=1;next} /^## \[/{f=0} f' CHANGELOG.md | grep -c 'verify!'`
  prints `0` today and must print `1` or more.
- **AC12 (check)** The fixture has no tabs, no trailing whitespace and
  no `address1`. From the repository root:
  `grep -cE "$(printf '\t')| +$|address1" spec/support/fixtures/address_response.json`
  prints a non-zero count today and must print `0`. The file must also
  still parse:
  `ruby -rjson -e 'JSON.parse(File.read("spec/support/fixtures/address_response.json"))'`
  exits 0.

## Order of work

1. [x] AC1, AC2: `#verify!` on `Bls::Core::Address` posts the serialized
   address to the verification path.
2. [x] AC12, then AC3, AC4: run the fixture check and see it fail,
   rewrite the fixture, then have `#verify!` return an address built
   from the response and add `#valid?`.
3. [x] AC6: `#valid?` on an address that was never verified.
4. [x] AC5: `Bls::Core::AddressNotVerifiedError` in
   `lib/bls/core/errors.rb`, raised by `#verify!` when the response is
   not successful.
5. [x] AC7: the fake spec's characterization example, green against the
   unchanged fake before anything in it moves.
6. [x] AC8, AC9, AC10: `Fake::Address` gains `verify!` and `valid?`, and
   the fake defines `AddressNotVerifiedError`.
7. [x] AC11: run the CHANGELOG check and see it print `0`, then add the
   entries under `## [Unreleased]`, `### Added`.

## Approach

- `lib/bls/core/resources/address.rb` (13 lines today, only
  `.build_from_response`). Add public `verify!` and `valid?`, and
  protected helpers for the verification path
  (`"#{api.base_url}/address/validate"`), the request body
  (`AddressSerializer.new(self).serializable_hash`, not memoised) and
  the success and failure outcomes. Copy the shape of
  `Fulfillment#create!` at `lib/bls/core/resources/fulfillment.rb:63`:
  `client.post(path:, body:)`, then an `if response.success?` / `else`
  that builds the result or raises `AddressNotVerifiedError.build(response)`.
  The verified address is `Address.build(response.data)`; the receiver
  is not changed. `valid?` returns `valid`.
- Size limits (Sandi Metz, from the **ruby-clean-code** skill): methods
  of five lines at most, so `verify!` posts and hands the response to a
  helper that holds the `if`/`else`. Use a block `if`/`else`, no
  modifier `if` on a working statement, no `&.`.
- Authentication is the `Bls::Core::Api` client every CORE resource
  uses (`Core::Object#client`). The old branch's basic-auth token call
  is not ported.
- `lib/bls/core/errors.rb`: `class AddressNotVerifiedError < ApiError; end`,
  beside the fulfillment errors.
- `lib/bls/core/testing/fake/address.rb`: `Fake::Address` becomes an
  `OpenStruct` subclass, as `Fake::Fulfillment` is
  (`lib/bls/core/testing/fake/fulfillment.rb:6`). `verify!` returns an
  address that is valid unless it was built with `valid: false`;
  `valid?` returns `valid`. `Fake::Address.new(zip: "12345")` and every
  other keyword used today must keep working.
- `lib/bls/core/testing/fake.rb`: add
  `class AddressNotVerifiedError < StandardError; end` beside the two
  fulfillment errors (line 77).
- `spec/support/fixtures/address_response.json`: rewrite with two-space
  indentation, no tabs, no trailing whitespace, snake_case keys
  (`validation_state`, `error_message`, `confirm_zip4`,
  `address_dpv_match_code`, `delivery_point_barcode`) and
  `street1` / `street2` in the suggested address, matching the other
  CORE fixtures. Keep `valid`, `residential`, `zip4` and `suggestions`.
- `spec/support/helpers/api_helper.rb`: `build_address_response(valid:)`
  and `ADDRESS_API_RESPONSE` stay as they are; they are now used.
- Specs follow `spec/core/resources/fulfillment_spec.rb:5-85`:
  `build(:address, ...)` from the existing `:address` factory, or
  `Bls::Core::Address.new(...)` where the example must control every
  attribute (AC2, since the factory sets attributes the serializer would
  also send); `stub_core_api_authentication`; `stub_api_response
  response: build_response(body: ...)`; `build_stubbed_core_api_client`
  with `allow(client).to receive(:post).and_call_original`. Four phases,
  one `expect` per example, no `let`, contexts starting with "when",
  `anything` for values an example does not assert.
- The fake spec requires `bls/core/testing/fake` and
  `bls/core/testing/fake/address` at its top, as the fulfillment fake
  spec does.
- `CHANGELOG.md`, under `## [Unreleased]` / `### Added`: `verify!` and
  `valid?` on `Bls::Core::Address`, `Bls::Core::AddressNotVerifiedError`,
  and the fake's `verify!`, `valid?` and error class. No version bump:
  the PR template forbids it in a feature PR.
- What travels with a change like this (from commit 7049d21, the
  fulfillment resource): resource, errors, fake, fake spec, fixture,
  helper and CHANGELOG. `lib/bls/core.rb` and `lib/bls/core/rspec.rb`
  already require every file touched; no new file under `lib/`.
- No new dependency and no generated file. `Gemfile.lock` does not
  change.
- Hand-over: pull request #33 ("Introduce Address Verification", body
  "WIP") needs a real title and description. The description must say
  that the response shape is unconfirmed (see **Open questions**), and
  that the endpoint and field names come from the human's answer, since
  no API documentation was available to link.

## Verification

- `bundle exec rake`, from the repository root. The only thing CI runs
  (`.circleci/config.yml`); the `Rakefile` default task is `spec` then
  `rubocop`. Baseline on this branch before the plan: 144 examples, 0
  failures.
- One file while working:
  `bundle exec rspec spec/core/resources/address_spec.rb`, from the
  repository root.
- RuboCop on the changed files, named explicitly, from the repository
  root, for example
  `bundle exec rubocop lib/bls/core/resources/address.rb lib/bls/core/errors.rb lib/bls/core/testing/fake.rb lib/bls/core/testing/fake/address.rb spec/core/resources/address_spec.rb spec/core/testing/fake/address_spec.rb`.
  `.rubocop.yml` sets `AllCops.Include` so the rake task inspects the
  `Rakefile` only; files have to be named to be inspected.
  `lib/bls/core/resources/address.rb`,
  `spec/core/resources/address_spec.rb` and
  `spec/support/helpers/api_helper.rb` have no offences today. Add none;
  leave offences that already exist in other files.
- The checks in AC11 and AC12.
- Not runnable locally: Hound (`.hound.yml`, RuboCop 1.22.1) comments on
  the pull request.
- The project has no type checker in CI, no formatter check and no
  build or documentation step.

## Interfaces and compatibility

- New public API: `Bls::Core::Address#verify!`, `#valid?`, and
  `Bls::Core::AddressNotVerifiedError`. Additions only; nothing existing
  changes for a caller of the real classes. Below 1.0 an addition is a
  minor release (README, "Releasing"); the release is its own PR.
- `Bls::Core::Testing::Fake::Address.new` returns a `Fake::Address`
  (an `OpenStruct` subclass) instead of a bare `OpenStruct`. It accepts
  the same keywords and answers the same readers. It also accepts
  attributes outside the old keyword list, which the old signature
  rejected with `ArgumentError`.
- An address held by a fulfillment now answers `valid?` (not valid until
  verified). Nothing in the gem calls it.
- Known consumer: the main client application tracks this gem's `main`.
  Nothing in it calls address verification yet.

## Edge cases

- Response not successful (4xx, 5xx): AC5. A 401 raises
  `Bls::AuthenticationError` from the client, as for every resource.
- Address never verified: AC6.
- Blank attributes are left out of the body by `AddressSerializer`. Not
  a criterion here: it is pinned once already, through
  `Fulfillment#request_body` ("excludes blank values from the address").
- Consumers running under the fake: AC8 to AC10.

## Out of scope

- Any handling of `suggestions`, `residential`, `zip4` or the validation
  state beyond what `Bls::Core::Object.build` gives the returned object.
- A narrower request body. `AddressSerializer` sends every non-blank
  attribute, so `name`, `company`, `zip4`, `country`, `email`, `phone`
  and `delivery_notes` are sent when the address has them.
- A unit spec for `AddressSerializer`.
- Verifying an address automatically when a fulfillment is created.
- README usage documentation (the Usage section is empty today).
- A version bump or release.
- Renaming the branch, and pushing it.

## Open questions

Decisions the human made on the proposal ("go ahead with the plan as
proposed", accepting every lean):

1. The behaviour is added to the existing `Bls::Core::Address`; no new
   class.
2. The method is `verify!`: it can raise, and `validate!` would borrow
   ActiveModel's name with different behaviour.
3. `verify!` returns a new address built from the response and leaves
   the receiver unchanged.
4. An unsuccessful response raises the new
   `Bls::Core::AddressNotVerifiedError`.
5. The request body is `AddressSerializer`'s, with `street1` and
   `street2`. Before the proposal the human answered that the endpoint
   is `/api/address/validate` with `street1` / `street2`.
6. The response shape is unconfirmed: no sample response or API
   documentation was available. The code reads only `valid`. The fixture
   is rewritten to snake_case with `street1` / `street2` on the
   assumption that this endpoint matches the other CORE responses. If
   the real response differs, only the fixture changes.
7. The fake is kept in step in this PR, valid by default, `valid: false`
   to simulate an invalid address.
8. An address that was never verified is not valid.
9. Work stays on `rl-address-verification` (pull request #33), although
   its slug has no leading verb.

The first half of the request, bringing the branch up to date, was done
before this plan by merging `origin/main` (the human's choice over a
rebase).
