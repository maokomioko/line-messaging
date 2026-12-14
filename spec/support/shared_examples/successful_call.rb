RSpec.shared_examples 'successful call' do |value:|
  it 'succeeds with the expected value' do
    expected = value.is_a?(Proc) ? instance_exec(&value) : value
    expect(result).to be_success_monad
    expect(result.value!).to eq(expected)
  end
end
