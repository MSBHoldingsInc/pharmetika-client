# frozen_string_literal: true

require_relative 'lib/pharmetika/version'

Gem::Specification.new do |spec|
  spec.name        = 'pharmetika-client'
  spec.version     = Pharmetika::VERSION
  spec.authors     = ['Nitesh Varma']
  spec.email       = ['nitesh@rugiet.com']

  spec.summary     = 'Ruby client for the Pharmetika Partner Platform API'
  spec.description = 'Internal Rugiet wrapper for the Pharmetika Partner Platform API ' \
                     '(medication order submit, fills, cancellations, formulary, and brands).'
  spec.homepage    = 'https://github.com/MSBHoldingsInc/pharmetika-client'
  spec.license     = 'UNLICENSED'
  spec.required_ruby_version = '>= 3.2.0'

  spec.metadata['homepage_uri']    = spec.homepage
  spec.metadata['source_code_uri'] = spec.homepage
  spec.metadata['rubygems_mfa_required'] = 'true'

  spec.files = Dir['lib/**/*.rb'] + ['README.md', 'CHANGELOG.md', 'LICENSE.txt']
  spec.require_paths = ['lib']

  spec.add_dependency 'faraday', '>= 2.0', '< 3.0'
end
