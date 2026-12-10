# frozen_string_literal: true

require 'simplecov'
SimpleCov.start do
  add_filter '/spec/'
  minimum_coverage 90
end

$LOAD_PATH.unshift File.expand_path('../lib', __dir__)

require 'pharmetika/client'
require 'webmock/rspec'

WebMock.disable_net_connect!(allow_localhost: true)

Dir[File.expand_path('support/**/*.rb', __dir__)].each { |f| require f }

RSpec.configure do |config|
  config.expect_with :rspec do |c|
    c.syntax = :expect
  end

  config.disable_monkey_patching!
  config.filter_run_when_matching :focus
  config.example_status_persistence_file_path = '.rspec_status'
end
