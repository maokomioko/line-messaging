RSpec.shared_examples 'failed call' do |failure_class: LineMessaging::ArgumentError, message: nil, fatal: true, **arg_overrides|
  it "fails with #{message || failure_class}" do
    actual = arg_overrides.any? ? described_class.new.call(**args, **arg_overrides) : result
    expect(actual).to be_failure
    expect(actual.failure).to be_a(failure_class) if failure_class
    expect(actual.failure.message).to eq(message) if message
    expect(actual.failure.fatal).to be(fatal) unless fatal.nil?
  end
end
