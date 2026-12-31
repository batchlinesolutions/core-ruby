# BatchlineSolutions

## Installation

Add the Git repository to your application's Gemfile:

```ruby
gem "bls-core", git: "https://github.com/batchlinesolutions/core-ruby.git", branch: "main"
```

Run `bundle install`. To pin a release, replace `branch: "main"` with
`tag:` and an existing [release tag](https://github.com/batchlinesolutions/core-ruby/tags).

## Getting Started

### Setup Work

```
# CORE API (Bls::Core::* resources: Product, Allergen, Ingredient, ...)
require "bls/core"

Bls::Core.configure do |config|
  config.username = "XXXXXX"
  config.password = "YYYYYY"
  config.environment = "staging"
end

# Partner API (Bls::Partner::* resources: Order, Menu, InventoryLevel, ...)
require "bls/partner"

Bls::Partner.configure do |config|
  config.client_id = "XXXXXX"
  config.client_secret = "YYYYYY"
  config.environment = "staging"
end
```

`Bls::Core` and `Bls::Partner` are independent. Require only the namespace
your application uses, or both.

### Usage

## Development

After checking out the repo, run `bin/setup` to install dependencies. Then, run
`rake spec` to run the tests. You can also run `bin/console` for an interactive
prompt that will allow you to experiment.

To install this gem onto your local machine, run `bundle exec rake install`.

## Releasing

A release is a pull request that bumps the version, followed by a `vx.y.z` tag
on `main`.

While the version is below 1.0, a release is minor for breaking changes and
additions, and patch for fixes. From 1.0, the gem follows
[Semantic Versioning](https://semver.org).

To release, open a pull request that does the following:

1. Bump `Bls::VERSION` in `lib/bls/version.rb`.
2. Add a `## [x.y.z] - YYYY-MM-DD` heading, with the release date, to
   `CHANGELOG.md`, above the entries being released.
3. Leave an empty `## [Unreleased]` section at the top of `CHANGELOG.md`.
4. Run `bundle install`, so that `Gemfile.lock` carries the new version.
5. Title the pull request `Release x.y.z`.

Once the pull request has merged, its author tags the merge commit on an
up-to-date `main` and pushes that tag.

```
git tag vx.y.z
git push origin vx.y.z
```

No GitHub release is created. The dated section in `CHANGELOG.md` is the
release note.

## Testing

For `rspec`, add the following line to your `spec/rails_helper.rb` or
`spec/spec_helper` if `rails_helper` does not exist:

```
require "bls/core/rspec"     # stubs Bls::Core with in-memory fakes
require "bls/partner/rspec"  # stubs Bls::Partner with in-memory fakes
```

## Contributing

Bug reports and pull requests are welcome on GitHub at
https://github.com/batchlinesolutions/core-ruby. This project is intended
to be a safe, welcoming space for collaboration, and contributors are expected
to adhere to the [code of conduct](https://github.com/batchlinesolutions/core-ruby/blob/main/CODE_OF_CONDUCT.md).

## License

The gem is available as open source under the terms of the [MIT License](https://opensource.org/licenses/MIT).

## Code of Conduct

Everyone interacting in the BatchlineSolutions project's codebases, issue
trackers, chat rooms and mailing lists is expected to follow the [code of conduct](https://github.com/batchlinesolutions/core-ruby/blob/main/CODE_OF_CONDUCT.md).
