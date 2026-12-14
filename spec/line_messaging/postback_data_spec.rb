RSpec.describe LineMessaging::PostbackData do
  it 'encodes non-blank pairs and round-trips through decode' do
    encoded = described_class.encode(v: 1, r: 'req-42', a: 'win', f: '12:00', t: '14:00', empty: '', skipped: nil)

    expect(encoded).to eq('v=1&r=req-42&a=win&f=12%3A00&t=14%3A00')
    expect(described_class.decode(encoded)).to eq(
      'v' => '1',
      'r' => 'req-42',
      'a' => 'win',
      'f' => '12:00',
      't' => '14:00'
    )
  end

  it 'enforces non-empty input and LINE 300-byte limit' do
    expect { described_class.encode(a: nil, b: '') }.to raise_error(LineMessaging::ArgumentError, 'params: empty')
    expect { described_class.encode(payload: 'x' * 300) }.to raise_error(LineMessaging::ArgumentError, 'data: max_300_bytes')
  end

  it 'returns nil for blank or malformed payloads' do
    expect(described_class.decode(nil)).to be_nil
    expect(described_class.decode('')).to be_nil
    expect(described_class.decode("a=\xFF")).to be_nil
  end
end
