require_relative 'lib/line_messaging/version'

Gem::Specification.new do |spec|
  spec.name        = 'line-messaging-client'
  spec.version     = LineMessaging::VERSION
  spec.authors     = ['Mike Eirih']
  spec.summary     = 'Ruby client for the LINE Messaging API'
  spec.description = 'One operation per LINE Messaging API endpoint, returning dry-monads Results, with long-lived ' \
                     'or stateless v3 access tokens, idempotent retry keys, webhook signature verification, ' \
                     'rich menus, media downloads and content-agnostic UI builders. Framework-free: the host ' \
                     'injects credentials, token storage and the rate limiter.'
  spec.license     = 'MIT'
  spec.homepage    = 'https://github.com/maokomioko/line-messaging'
  spec.required_ruby_version = '>= 4.0'
  spec.metadata['allowed_push_host'] = 'https://rubygems.org'
  spec.metadata['source_code_uri'] = 'https://github.com/maokomioko/line-messaging'
  spec.metadata['changelog_uri'] = 'https://github.com/maokomioko/line-messaging/blob/main/CHANGELOG.md'
  spec.metadata['bug_tracker_uri'] = 'https://github.com/maokomioko/line-messaging/issues'
  spec.metadata['rubygems_mfa_required'] = 'true'

  spec.files         = %w[CHANGELOG.md LICENSE README.md] + Dir['lib/**/*.rb'] + Dir['sig/**/*.rbs']
  spec.require_paths = ['lib']

  spec.add_dependency 'activesupport', '~> 8.1'
  spec.add_dependency 'dry-monads', '~> 1.10'
  spec.add_dependency 'faraday', '~> 2.14'
  spec.add_dependency 'faraday-retry', '~> 2.4'
  spec.add_dependency 'oj', '~> 3.17'
end
