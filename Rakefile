# frozen_string_literal: true

require "bundler/gem_tasks"

Rake::Task.tasks.
  select { |task| task.name.start_with?("release") }.
  each(&:clear)

require "rspec/core/rake_task"

RSpec::Core::RakeTask.new(:spec)

require "rubocop/rake_task"

RuboCop::RakeTask.new

task default: [:spec, :rubocop]
