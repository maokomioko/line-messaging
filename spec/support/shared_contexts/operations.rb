RSpec.shared_context 'with operations' do
  subject(:result) { described_class.new.call(**args) }

  let(:args) { {} }
end

RSpec.configure do |config|
  config.include_context 'with operations', file_path: %r{spec/line_messaging/.+/.+_spec\.rb}
end
