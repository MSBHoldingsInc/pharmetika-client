# frozen_string_literal: true

require 'rbconfig'

# Each lib file must be requirable on its own (it requires its own
# dependencies), not only via the pharmetika/client entry point.
RSpec.describe 'standalone file loadability' do
  require_paths = %w[
    pharmetika/version
    pharmetika/errors
    pharmetika/configuration
    pharmetika/auth/token_manager
    pharmetika/connection
    pharmetika/resources/base
    pharmetika/resources/medication_orders
    pharmetika/resources/pharmacies
    pharmetika/resources/brands
    pharmetika/client
  ]

  lib_dir = File.expand_path('../../lib', __dir__)

  require_paths.each do |req|
    it "requires #{req} in a fresh process" do
      loaded = system(
        { 'BUNDLE_GEMFILE' => nil, 'RUBYOPT' => nil },
        RbConfig.ruby, '-I', lib_dir, '-e', "require '#{req}'",
        out: File::NULL, err: File::NULL
      )
      expect(loaded).to be(true)
    end
  end
end
