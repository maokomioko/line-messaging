RSpec.describe LineMessaging::RichMenus::Users::Unlink do
  let(:args) { { user_id: 'U123' } }

  context 'with valid arguments' do
    before { stub_line(:delete, 'v2/bot/user/U123/richmenu') }

    it_behaves_like 'successful call', value: {}
  end

  context 'with invalid arguments' do
    it_behaves_like 'failed call', message: 'user_id: required', user_id: ''
  end
end
