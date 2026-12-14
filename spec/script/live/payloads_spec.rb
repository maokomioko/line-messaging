require_relative '../../../script/live/payloads'

RSpec.describe Live::Payloads do
  describe '.rich_menu_png' do
    it 'generates a valid 2500x843 RGB PNG under 1 MB' do
      png = described_class.rich_menu_png

      expect(png.byteslice(0, 8)).to eq(described_class::PNG_SIGNATURE)
      expect(png.bytesize).to be < 1_048_576
      expect(png.byteslice(12, 4)).to eq('IHDR')
      width, height, bit_depth, color_type = png.byteslice(16, 10).unpack('NNCC')
      expect([width, height, bit_depth, color_type]).to eq([2500, 843, 8, 2])
      expect(png.byteslice(-12, 12)).to include('IEND')
    end
  end

  describe '.rich_menu_attributes' do
    it 'matches the PNG dimensions and defines clickable areas' do
      attrs = described_class.rich_menu_attributes

      expect(attrs[:size]).to eq(width: 2500, height: 843)
      expect(attrs[:areas]).not_to be_empty
    end
  end

  describe '.flex_card' do
    it 'builds a Flex bubble message with quick reply actions' do
      message = described_class.flex_card

      expect(message[:type]).to eq('flex')
      expect(message.dig(:contents, :type)).to eq('bubble')
      expect(message.dig(:quickReply, :items)).not_to be_empty
    end
  end

  describe '.flex_carousel' do
    it 'builds a Flex carousel message with two bubbles' do
      message = described_class.flex_carousel

      expect(message[:type]).to eq('flex')
      expect(message.dig(:contents, :type)).to eq('carousel')
      expect(message.dig(:contents, :contents).size).to eq(2)
    end
  end
end
