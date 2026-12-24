## [Unreleased]

### Breaking changes

- `to_json` on `Bls::Partner::RecipientSerializer`,
  `Bls::Partner::OrderItemSerializer`, `Bls::Partner::MenuItemSerializer`,
  `Bls::Core::AddressSerializer` and `Bls::Core::FulfillmentItemSerializer`
  now returns a JSON String. Use `serializable_hash` for the Hash: a caller
  that used the result of `to_json` as a Hash has to change.

### Added

- `Bls::Partner::Order` accepts `approved_carriers:`, an array of carrier
  names (`nil` by default), and sends it in the create request body when
  carriers are given. With `nil` or an empty array the key is left out.
- `Bls::Core::Address#verify!` asks CORE whether an address is deliverable and
  returns a new address built from the response, whose `valid?` gives CORE's
  answer. An address that was never verified is not valid.
- `Bls::Core::AddressNotVerifiedError`, raised by `verify!` when the response
  is not successful.
- The testing fake's address has `verify!` and `valid?`, and the fake defines
  `AddressNotVerifiedError`. A fake address is verified as valid unless it is
  built with `valid: false`.

### Changed

- The serializers are built on `ActiveModel::Serializers::JSON`, through the
  new `Bls::Serializer` base class. `activemodel` is a new runtime
  dependency.
- An order item with no `protein_sku` is sent with `protein_sku` as `null`
  instead of raising `NoMethodError`. Likewise, serializing a menu item
  with an attribute that was never set gives `null` for it, and a
  recipient attribute that was never set is left out of `ship_to`,
  instead of raising `NoMethodError`.

## [0.3.0] - 2026-12-10

### Added

- `Bls::Core::Fulfillment`, a CORE API (`Bls::Core::Object`) resource for
  creating, retrieving, listing and cancelling fulfillments. `create!` requires
  an `idempotency_key:` and sends it as the `X-Idempotency-Key` header.
  `retrieve_all` requires `page:` and returns a `Bls::Core::Page`. Its
  attributes match the V2 create payload, including `zip`; validation options
  are passed as `skip_temperature_check:` and `skip_address_validation:`.
- `Bls::Core::Page` to hold one page of a listing: its `content`,
  `total_pages` and `total_elements`.
- `Bls::Core::Shipment` to hold shipments returned with a fulfillment.
- `Bls::Core::Address` and `Bls::Core::FulfillmentItem` to hold a
  fulfillment's address and items.
- `Bls::Core::AddressSerializer` and `Bls::Core::FulfillmentItemSerializer`
  to build the address and items of the create request body.
- Test fakes for `Fulfillment`, `Address`, `FulfillmentItem` and `Shipment`
  in `bls/core/rspec`, with `FulfillmentNotCreatedError`,
  `FulfillmentNotCancelledError` and `Page`.
- `Bls::Core::FulfillmentNotCreatedError` and
  `Bls::Core::FulfillmentNotCancelledError`.
- `Bls::ApiClient` can send query params on GET and headers on POST, and
  its responses carry the HTTP `status`.

### Changed

- API error messages describe the response's `validation_errors` (for
  example `address.zip is invalid`) when it has no `details`. The list is
  also available as `details`. When the body has no `status`, the error
  takes the response's HTTP status.

## [0.2.0] - 2026-11-23

### Breaking changes

- Resources backed by the v1 Partner API moved from `Bls::Core` to the new
  `Bls::Partner` namespace: `Order`, `OrderItem`, `Menu`, `MenuItem`,
  `Recipient`, `InventoryLevel`, their serializers, and the base class (`Bls::Partner::Object`).
- `Bls::Core::V1` was renamed to `Bls::Partner::Api` and `Bls::Core::V2`
  to `Bls::Core::Api` (each with its own `Authenticator`).
- `Bls::Core::Api#base_url` now includes the `/api` path prefix.
- `require "bls/core"` no longer loads `Bls::Partner`. Use
  `require "bls/partner"` for the Partner API.
- `OrderNotCreatedError` and `OrderNotCancelledError` moved to `Bls::Partner`.
- Shared plumbing moved to `Bls`: `Bls::ApiClient`, `Bls::Authorization::*`,
  `Bls::ApiOperations::Retrieve`, `Bls::ApiError`,
  `Bls::ResourceRetrievalError` and `Bls::AuthenticationError`.
- `Bls::Core::ObjectV2` was renamed to `Bls::Core::Object`. It no longer
  inherits from the v1 base class (now `Bls::Partner::Object`).
- `client_id`/`client_secret` moved from `Bls::Core.configure` to
  `Bls::Partner.configure`. `Bls::Core.configure` takes `username`,
  `password` and `environment`.
- `Bls::Partner::Api` takes and exposes `client_id` and `client_secret`
  instead of `username` and `password`.
- Test fakes split into `Bls::Core::Testing::Fake` and
  `Bls::Partner::Testing::Fake`. `bls/core/rspec` stubs `Bls::Core` and the
  new `bls/partner/rspec` stubs `Bls::Partner`.
- `Bls::Core::VERSION` was replaced by `Bls::VERSION`, defined in
  `lib/bls/version.rb`.

### Changed

- `activesupport` is now a declared runtime dependency, and `require "bls"`
  loads the `blank?`/`present?` core extensions the gem relies on.

## [0.1.0] - 2023-03-12

- Initial release
