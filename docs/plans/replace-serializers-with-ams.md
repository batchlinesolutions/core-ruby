# Replace the hand-written serializers with ActiveModel serialization

Issue: https://github.com/batchlinesolutions/core-ruby/issues/50

## Goal

The gem's five serializers are built on `ActiveModel::Serializers::JSON`,
through a small `Bls::Serializer` base class, instead of hand-written
`SimpleDelegator` classes, with `activemodel` as the one new runtime
dependency. The JSON bodies sent to the CORE and Partner APIs are what
they are today: this is a behavior-preserving refactor, with the one edge
recorded under **Edge cases**.

**Revised after the review on PR #54.** The plan first used the
`active_model_serializers` gem (AMS `~> 0.10`). The review blocked that:
gobble, the gem's main consumer, pins `active_model_serializers "0.8.3"`
and tracks this gem's `main`, so its bundle could not resolve; AMS also
made `actionpack` a runtime dependency and loaded a Railtie in the host
app. The human accepted the review's alternative ("accept all changes,
update the plan and then implement #1"). Where the sections below
changed, they describe the code as it is after that rework (Order of
work, item 8).

## Acceptance criteria

Criteria 1–9 are **characterization tests**. Each must be green against
the code as it is today, before any file under `lib/` changes, and must
stay green afterwards. If one goes red during the refactor, the code is
wrong, not the expectation. Every expected value is a literal, and every
value asserted is set in the example's own setup, never taken from a
factory default.

### Unit (resource spec) — `spec/core/resources/fulfillment_spec.rb`, `#request_body`

1. The address is sent under `address` with the attributes it has,
   including `delivery_notes`. (Covered today by "assigns the address
   delivery notes".)
2. When an address value is blank (an empty `street2`), its key is
   omitted from the address. (Covered today by "excludes blank values
   from the address".)
3. An item with only `code` and `quantity` set is sent as exactly
   `{ code:, quantity: }`. (Covered today by "assigns the item code".)
4. When an item has a `reference_item_id` and a `packaging_group`, both
   are sent with it. (New example.)

### Unit (resource spec) — `spec/partner/resources/order_spec.rb`, `#create!` group

Asserted on `order.request_body`, as the neighbouring examples do.

5. The recipient is sent under `ship_to` with its ten attributes:
   `name`, `street1`, `street2`, `city`, `state`, `zip`, `zip4`, `email`,
   `phone`, `delivery_instructions`.
6. When a recipient value is blank (an empty `street2`), its key is
   omitted from `ship_to`. (Covered today by "a recipient address value
   is an empty string / excludes it from the request body".)
7. Each item is sent under `items` as exactly
   `{ sku:, protein_sku:, quantity: }`.
8. When an item's `protein_sku` is set to nil, the item is still sent
   with the key: `protein_sku: nil`. (New example. The item is built
   with `protein_sku: nil` set explicitly; see **Edge cases** for the
   unset case.)

### Unit (serializer spec) — `spec/partner/serializers/menu_item_serializer_spec.rb`

`MenuItemSerializer` has no caller in the gem, so it cannot be pinned
through its use. This one spec file is an exception the human approved
(see **Open questions**, 7).

9. A menu item is serialized as exactly `{ id:, sku:, name: }`. The
   example calls `serializable_hash` on the serializer (`as_json` gives
   String keys under `ActiveModel::Serializers::JSON`). The example was
   written against `to_json` first, green against the hand-written
   class, moved to `as_json` when the serializer went onto AMS, and to
   `serializable_hash` in the review rework (Order of work, item 8).
   The expected Hash never changed.

### Checks

10. **check** — no hand-written serializer remains. From the repository
    root: `grep -rn "SimpleDelegator" lib` prints nothing. Today it
    prints 5 lines.
11. **check** — no serializer overrides `to_json`. From the repository
    root:
    `bundle exec rubocop --only Lint/ToJSON lib/bls/partner/serializers/menu_item_serializer.rb lib/bls/partner/serializers/order_item_serializer.rb lib/bls/partner/serializers/recipient_serializer.rb`
    reports `no offenses detected`. Today it reports 3 offenses (each
    defines `to_json` with no arguments).

## Existing tests that change

Both in `spec/partner/resources/order_spec.rb`. They are listed because
their expected values are built from the serializers, whose `to_json`
stops returning a Hash; what they assert about the request body does not
change.

- **changes** — "assigns the recipient in the request body" (line 37).
  Today it expects `result[:ship_to]` to equal
  `Bls::Partner::RecipientSerializer.new(recipient).to_json`. Afterwards
  it expects a literal Hash of the ten recipient attributes, each set in
  the example's setup (criterion 5).
- **changes** — "assigns the order items in the request body" (line 67).
  Today it expects `result[:items]` to equal an Array built from
  `Bls::Partner::OrderItemSerializer`. Afterwards it expects a literal
  Array with `sku`, `protein_sku` and `quantity` set in the example's
  setup (criterion 7).

Nothing else changes. The `#request_body` examples in
`spec/core/resources/fulfillment_spec.rb` already assert literals and
stay as they are. `spec/partner/resources/inventory_level_spec.rb`
(`#to_json`) is not touched. No other spec names a serializer.

## Order of work

1. [x] Pin the current output (criteria 1–9), with no file under `lib/`
   changed: rewrite the two `order_spec.rb` examples listed under
   **Existing tests that change** with literal expectations (5, 7); add
   the new examples for 4 and 8; add
   `spec/partner/serializers/menu_item_serializer_spec.rb` calling
   `to_json` (9). Confirm the existing examples for 1, 2, 3 and 6 are
   present. Run the three spec files: every example is green against
   the unmodified code.
2. [x] Run the two checks (criteria 10 and 11) and see each fail for the
   stated reason: `grep` prints 5 lines, RuboCop reports the
   `Lint/ToJSON` offenses.
3. [x] Add the dependencies: `activemodel` and
   `active_model_serializers` in `bls-core.gemspec`, `Gemfile.lock`
   regenerated with `bundle install`, `require
   "active_model_serializers"` in `lib/bls.rb`, and
   `ActiveModel::Serialization` included in both `Object` base classes.
   The suite stays green.
4. [x] Convert the Core serializers (criteria 1–4 stay green):
   `AddressSerializer` and `FulfillmentItemSerializer` on AMS, and
   `Fulfillment#items_serialized` / `#address_serialized` calling
   `as_json`.
5. [x] Convert the Partner serializers (criteria 5–9 stay green):
   `RecipientSerializer`, `OrderItemSerializer` and `MenuItemSerializer`
   on AMS, `Order#items_json` / `#ship_to` calling `as_json`, and the
   menu item spec's call changed from `to_json` to `as_json`.
6. [x] Remove `require "delegate"` from `lib/bls.rb`, then run the two
   checks again (criteria 10 and 11): both pass.
7. [x] Add the `CHANGELOG.md` entries under `[Unreleased]`, then run
   everything under **Verification**.
8. [x] Review rework (PR #54), replacing what items 3–5 did with AMS:
   add `Bls::Serializer` (`lib/bls/serializer.rb`, required from
   `lib/bls.rb`); the five serializers inherit from it; the four
   resource call sites and the menu item spec call `serializable_hash`;
   `include ActiveModel::Serialization` comes out of both `Object` base
   classes; `lib/bls.rb` requires `active_model` instead of
   `active_model_serializers` and drops the `deep_dup` require; the
   gemspec drops `active_model_serializers`; `Gemfile.lock` regenerated;
   the `CHANGELOG.md` entries reworded. Criteria 1–11 stay green.

## Approach

**Dependencies**

- `bls-core.gemspec`: `spec.add_dependency "activemodel", ">= 5.0"` (the
  same bound as `activesupport`), kept in alphabetical order with the
  existing line. `active_model_serializers` is **not** a dependency: it
  conflicts with the 0.8.3 pin in gobble and brings in `actionpack` and
  a Railtie (review on PR #54).
- `Gemfile.lock` is generated: run `bundle install` from the repository
  root. Never edit it by hand. It adds `activemodel` 7.0.5.1 and nothing
  else; `activesupport` stays on its locked 7.0.x line.

**Loading** — `lib/bls.rb`

- Add `require "active_model"` with the other third-party requires at
  the top, in alphabetical order, and `require "bls/serializer"` with
  the gem's own shared files. Both `bls/core` and `bls/partner` use
  them, so they belong in the shared entry point, not in either
  namespace's file.
- Remove `require "delegate"` once no serializer uses `SimpleDelegator`
  (nothing else in `lib/` or `spec/` uses a delegator).
- `lib/bls/core.rb` and `lib/bls/partner.rb` keep their serializer
  requires as they are. No `require_relative`.

**Resources**

- `lib/bls/core/resources/object.rb` and
  `lib/bls/partner/resources/object.rb` do not change: the serializer
  reads from the resource with `public_send`, so the resources need no
  `ActiveModel::Serialization`. An attribute the `OpenStruct` does not
  hold reads as `nil`, so the `self[:attr]` workaround the Core
  serializers carried is not needed afterwards.
- `lib/bls/core/resources/fulfillment.rb`: `items_serialized` (line 161)
  and `address_serialized` (line 168) call `serializable_hash` instead
  of `to_json`. Nothing else in the class changes; `request_body` and
  its helpers stay (moving them is issue #52).
- `lib/bls/partner/resources/order.rb`: `items_json` (line 100) and
  `ship_to` (line 105) call `serializable_hash` instead of `to_json`.
  Nothing else changes; `request_body` stays memoised.

**Serializers** — one class per file, nested in `module Bls; module
Core` or `module Partner` like today, each inheriting from
`Bls::Serializer` and declaring its fields with `attributes`.
`Bls::Serializer` (`lib/bls/serializer.rb`) includes
`ActiveModel::Serializers::JSON`, holds the wrapped `object`, keeps the
declared names in a class attribute, and reads each one from the object
in `read_attribute_for_serialization`

| Class | Attributes | Rule for empty values (as today) |
|---|---|---|
| `Core::AddressSerializer` | `name`, `company`, `street1`, `street2`, `city`, `state`, `zip`, `zip4`, `country`, `email`, `phone`, `delivery_notes` | blank values omitted |
| `Core::FulfillmentItemSerializer` | `reference_item_id`, `code`, `packaging_group`, `quantity` | nil values omitted |
| `Partner::RecipientSerializer` | `name`, `street1`, `street2`, `city`, `state`, `zip`, `zip4`, `email`, `phone`, `delivery_instructions` | blank values omitted |
| `Partner::OrderItemSerializer` | `sku`, `protein_sku`, `quantity` | nothing omitted; nil is sent |
| `Partner::MenuItemSerializer` | `id`, `sku`, `name` | nothing omitted; nil is sent |

- Where a rule omits values, apply it to the Hash ActiveModel builds
  (override `serializable_hash`, call `super`, filter) through a
  protected method whose name says what it does
  (`without_blank_values`, `without_nil_values`), not an inline block.
  The base class holds only what all five share (the object, the
  declared attributes, reading them); each serializer keeps its own
  nil/blank rule.
- No `to_json` is hand-written anywhere; ActiveModel and ActiveSupport
  provide it, returning a JSON String. Callers that need the Hash use
  `serializable_hash`, which returns symbol keys. `as_json` returns
  String keys, so the resources do not use it.
- Call serializers directly (`Serializer.new(object).serializable_hash`).

**What travels with the change**

- `CHANGELOG.md`, under `[Unreleased]`, with no version heading or date:
  - a `### Breaking changes` entry (the heading 0.2.0 uses): `to_json`
    on `Bls::Partner::RecipientSerializer`, `OrderItemSerializer` and
    `MenuItemSerializer`, and on `Bls::Core::AddressSerializer` and
    `FulfillmentItemSerializer`, now returns a JSON String; the Hash is
    `serializable_hash`;
  - that `activemodel` is a new runtime dependency and the serializers
    are built on `Bls::Serializer`;
  - that an order item with no `protein_sku` is sent as `null` instead
    of raising `NoMethodError`.

  If PR #53 (Release 0.3.0) has merged by then, rebase first so the
  entries sit under the new `[Unreleased]`.
- Not touched: `Bls::Partner::Testing::Fake::MenuItemSerializer` and
  the Core fakes, `sig/bls-core.rbs` (declares only `VERSION`), the
  README (does not mention serializers).

**Conventions to keep** (from the peers and `pr_learnings.md`)

- No modifier-form conditionals, no `&.`, methods of five lines or
  fewer, helpers under `protected`.
- Double-quoted strings, trailing commas in multi-line literals, lines
  of 80 columns or fewer, `# frozen_string_literal: true` at the top of
  every `lib/` file.
- Inside the gem's modules, no redundant namespace prefix.
- Specs: four phases separated by blank lines, one `expect` per example,
  FactoryBot for data, no `let`, parenthesised matcher arguments,
  contexts that start with "when", the class named explicitly (never
  `described_class`), no type assertions.

## Verification

All from the repository root.

- `bundle exec rake` — what CI runs (`.circleci/config.yml`; default
  task in `Rakefile`): the spec suite, then RuboCop. Baseline before
  this work: 137 examples, 0 failures; RuboCop inspects 1 file.
- One file while working: `bundle exec rspec
  spec/partner/resources/order_spec.rb` (likewise
  `spec/core/resources/fulfillment_spec.rb` and
  `spec/partner/serializers/menu_item_serializer_spec.rb`).
- `bundle exec rubocop` followed by **each changed or added file by its
  explicit path** (`lib/bls.rb`, `lib/bls/serializer.rb`,
  `fulfillment.rb`, `order.rb`, the five serializers, and the changed
  spec files). `.rubocop.yml`'s `AllCops: Include` makes `bundle exec
  rake` inspect only the Rakefile; explicit file paths are inspected.
- `bundle install` — regenerates `Gemfile.lock`; needs network.
- The two commands of criteria 10 and 11.
- Not available locally: Hound (`.hound.yml`) runs RuboCop on the pull
  request. The project has no type checker, no separate formatter check
  and no build step beyond the above.

## Interfaces and compatibility

- **Runtime dependencies.** Consumers of the gem now install
  `activemodel` (`>= 5.0`), which a Rails app already has. Nothing
  constrains a consumer's `active_model_serializers` version.
- **`Bls::Serializer`** is a new public class.
- **`to_json` on the five serializers** returned a Hash and now returns
  a JSON String; the Hash is `serializable_hash`. Gobble's
  `app/models/regional_menus/menu_items_external_id_assigner.rb` uses
  the result of `MenuItemSerializer#to_json` as a Hash and has to
  change when gobble updates the gem. The three Partner serializers
  shipped in 0.2.0, so a consumer calling them directly is affected.
  The two Core serializers are under `[Unreleased]` on `main`, and
  become released if PR #53 merges first. The project is pre-1.0 and
  records such changes under `### Breaking changes` in the changelog;
  it has no deprecation convention.
- **`require "delegate"`** is no longer loaded by `bls`. A consumer
  relying on the gem to load it would have to require it.
- **The HTTP bodies sent to the CORE and Partner APIs do not change**,
  apart from the edge below.

## Edge cases

- Blank address and recipient values are omitted (criteria 2, 6).
- Nil fulfillment item values are omitted (criterion 3).
- A nil `protein_sku` on an order item is sent as nil (criterion 8).
- **The one behavior change.** An order item (or menu item) on which an
  attribute was never set at all raises `NoMethodError` in the
  hand-written serializer today, because `SimpleDelegator` forwards
  only what the `OpenStruct` responds to. Under `Bls::Serializer` it is
  sent as `null`. The human accepted this; it is recorded in the changelog and
  has no test, because it cannot be green both before and after.
- A resource built with `Object.build` (through `JSON.parse`) and one
  built with `new` both serialize: both are `OpenStruct`s.
- `false` and `0` are blank to ActiveSupport. No address or recipient
  attribute holds either today; the blank rule is kept as it is.

## Out of scope

- Extracting `Fulfillment#request_body` into a `FulfillmentSerializer`
  (issue #52) and splitting the fulfillment spec (issue #51).
- `Partner::Order#request_body`, its memoisation, and the bare `super`
  in `Order#initialize`.
- `Partner::InventoryLevel#to_json`, a hand-written `to_json` on a
  resource that issue #50 does not name.
- `Bls::Partner::Testing::Fake::MenuItemSerializer`.
- The older examples in `order_spec.rb` that this plan does not list
  (context names without "when", a type assertion, a `begin`/`rescue`).
- `.rubocop.yml`'s `AllCops: Include` and the RuboCop version.
- Excluding `docs/` from the gem package (`spec.files` takes everything
  `git ls-files` lists outside `bin/`, `spec/` and dotfiles, so this
  plan file ships with the gem until that changes).

## Open questions

Nothing is waiting on the human. Decisions the human made on the
proposal ("go ahead, delete the existing branch which cant be used", a
go-ahead that accepted every lean as written):

1. **Branch** — a new branch from `origin/main`, not the older local
   branch `rl-replace-core-serializers-with-ams` (pre-squash history,
   Core only, also did #52). The human asked for that branch to be
   deleted; the planner does not delete branches, so that is left for
   the human to do.
2. **One pull request** for Core and Partner together.
3. **AMS `~> 0.10` and `activemodel >= 5.0`**, knowing AMS brings in
   `actionpack` and is in maintenance mode. *Reversed after the review
   on PR #54:* `activemodel >= 5.0` only, with
   `ActiveModel::Serializers::JSON`.
4. **`to_json` changes its return type**, recorded as a breaking change.
5. **Each serializer keeps its own nil/blank rule**; no shared base
   class. *Changed after the review on PR #54:* a `Bls::Serializer`
   base class holds what `ActiveModel::Serializer` used to provide;
   each serializer still keeps its own rule.
6. **An unset order item attribute is sent as `null`** instead of
   raising.
7. **`MenuItemSerializer` gets one serializer spec**, an approved
   exception to the team rule against serializer unit specs, because
   nothing in the gem calls it.
8. **`InventoryLevel#to_json` is left alone.**
9. **The Partner fake `MenuItemSerializer` is left alone.**
10. **Plans live in `docs/plans/`.**

Judgment calls made while writing the plan:

- The ActiveModel require goes in `lib/bls.rb` rather than in `core.rb`
  and `partner.rb`, because both use it.
- Criterion 9 was written against `to_json` first and switched when the
  serializer converted, since no Hash-returning call exists both before
  and after.
- In the review rework, `Bls::Serializer#attributes` builds its Hash
  with `to_h` rather than the review's `index_with`, and sets the class
  attribute's default by assignment rather than `default:`, so the
  class does not need a newer ActiveSupport than the gemspec's
  `>= 5.0` allows.

History: the request began as issue #52, was changed by the human to
"#52 with AMS", and then to "just focus on solving issue #50". Issue
#52 needs its own planner run after this merges.
