RSpec.describe LineMessaging::RichMenus::Create do
  let(:args) { { attributes: } }
  let(:attributes) { { size: { width: 2500, height: 843 }, selected: true, name: 'Main', chatBarText: 'Menu', areas: [] } }

  context 'with valid arguments' do
    it 'posts the rich menu attributes' do
      stub_line(:post, 'v2/bot/richmenu', body: { richMenuId: 'richmenu-1' })

      expect(result).to be_success_monad
      expect(result.value!).to eq(richMenuId: 'richmenu-1')
      expect(a_line_request(:post, 'v2/bot/richmenu', body: attributes)).to have_been_made.once
    end
  end

  context 'with invalid arguments' do
    it_behaves_like 'failed call', message: 'attributes: required', attributes: {}
  end
end
