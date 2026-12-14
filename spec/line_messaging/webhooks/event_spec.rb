RSpec.describe LineMessaging::Webhooks::Event do
  it 'normalizes group postback events from string- or symbol-keyed hashes' do
    event = described_class.new(
      type: 'postback',
      mode: 'active',
      timestamp: 1_797_235_200_000,
      webhookEventId: 'evt-1',
      replyToken: 'reply-1',
      deliveryContext: { isRedelivery: true },
      source: { type: 'group', groupId: 'Cgroup1', userId: 'Ucleaner1' },
      postback: { data: 'v=1&a=pick', params: { time: '14:00' } }
    )

    expect(event).to have_attributes(
      type: 'postback',
      mode: 'active',
      active?: true,
      standby?: false,
      webhook_event_id: 'evt-1',
      redelivery?: true,
      timestamp_ms: 1_797_235_200_000,
      occurred_at: Time.at(1_797_235_200).utc,
      source_type: 'group',
      group?: true,
      direct?: false,
      room?: false,
      group_id: 'Cgroup1',
      user_id: 'Ucleaner1',
      chat_id: 'Cgroup1',
      reply_token: 'reply-1',
      postback_data: 'v=1&a=pick',
      postback_time: '14:00'
    )
  end

  it 'resolves 1:1 user chat_id, standby mode, quoted replies and self mentions' do
    direct = described_class.new(
      'type' => 'message',
      'mode' => 'standby',
      'source' => { 'type' => 'user', 'userId' => 'Uuser99' },
      'message' => {
        'id' => 'msg-9',
        'type' => 'text',
        'text' => '@bot hello',
        'quoteToken' => 'qt-9',
        'quotedMessageId' => 'msg-1',
        'markAsReadToken' => 'mar-9',
        'mention' => { 'mentionees' => [{ 'type' => 'user', 'isSelf' => true }] }
      }
    )

    expect(direct).to have_attributes(
      direct?: true,
      group?: false,
      standby?: true,
      active?: false,
      chat_id: 'Uuser99',
      message_id: 'msg-9',
      message_type: 'text',
      message_text: '@bot hello',
      quote_token: 'qt-9',
      quoted_message_id: 'msg-1',
      mark_as_read_token: 'mar-9',
      self_mentioned?: true
    )
  end

  it 'resolves room chat_id and returns false when mention does not target the bot' do
    room = described_class.new(
      'type' => 'message',
      'source' => { 'type' => 'room', 'roomId' => 'Rroom1', 'userId' => 'U1' },
      'message' => {
        'mention' => { 'mentionees' => [{ 'type' => 'user', 'isSelf' => false }] }
      }
    )

    expect(room).to have_attributes(room?: true, chat_id: 'Rroom1', self_mentioned?: false)
  end
end
