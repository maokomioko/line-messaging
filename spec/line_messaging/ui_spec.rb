RSpec.describe LineMessaging::UI do
  describe 'message builders' do
    it 'builds text, flex, image, location and sticker hashes with recursive camelCase keys and false preservation' do
      quick_reply = described_class::QuickReply.build(
        described_class::Actions.camera(label: 'Photo'),
        described_class::Actions.camera_roll(label: 'Library')
      )
      sender = described_class.sender(name: 'Helper', icon_url: 'https://example.com/icon.png')

      expect(described_class.text('Hello', quick_reply:, sender:, quote_token: 'qt-1')).to eq(
        type: 'text',
        text: 'Hello',
        quickReply: {
          items: [
            { type: 'action', action: { type: 'camera', label: 'Photo' } },
            { type: 'action', action: { type: 'cameraRoll', label: 'Library' } }
          ]
        },
        sender: { name: 'Helper', iconUrl: 'https://example.com/icon.png' },
        quoteToken: 'qt-1'
      )

      expect(
        described_class.image(
          original_content_url: 'https://a.example/o.jpg',
          preview_image_url: 'https://a.example/p.jpg'
        )
      ).to eq(
        type: 'image',
        originalContentUrl: 'https://a.example/o.jpg',
        previewImageUrl: 'https://a.example/p.jpg'
      )

      expect(
        described_class.location(
          title: 'Home',
          address: 'Tokyo',
          latitude: 35.68,
          longitude: 139.76
        )
      ).to eq(
        type: 'location',
        title: 'Home',
        address: 'Tokyo',
        latitude: 35.68,
        longitude: 139.76
      )

      expect(described_class.sticker(package_id: '11537', sticker_id: '52002734')).to eq(
        type: 'sticker',
        packageId: '11537',
        stickerId: '52002734'
      )
    end
  end

  describe LineMessaging::UI::Actions do
    it 'builds postback, message, uri, datetime_picker, location, rich_menu_switch and clipboard actions' do
      expect(
        described_class.postback(
          label: 'Confirm',
          data: 'id=1',
          display_text: 'Confirmed'
        )
      ).to eq(
        type: 'postback',
        label: 'Confirm',
        data: 'id=1',
        displayText: 'Confirmed'
      )
      expect(described_class.message(label: 'Help', text: 'help')).to eq(
        type: 'message',
        label: 'Help',
        text: 'help'
      )
      expect(
        described_class.uri(
          label: 'Open',
          uri: 'https://liff.line.me/123',
          alt_uri: { desktop: 'https://example.com' }
        )
      ).to eq(
        type: 'uri',
        label: 'Open',
        uri: 'https://liff.line.me/123',
        altUri: { desktop: 'https://example.com' }
      )
      expect(
        described_class.datetime_picker(
          label: 'Time',
          data: 'pick=time',
          mode: 'time',
          initial: '12:00'
        )
      ).to eq(
        type: 'datetimepicker',
        label: 'Time',
        data: 'pick=time',
        mode: 'time',
        initial: '12:00'
      )
      expect(described_class.location(label: 'Pin')).to eq(type: 'location', label: 'Pin')
      expect(
        described_class.rich_menu_switch(
          rich_menu_alias_id: 'tab-2',
          data: 'tab=2',
          label: 'Tab 2'
        )
      ).to eq(
        type: 'richmenuswitch',
        label: 'Tab 2',
        richMenuAliasId: 'tab-2',
        data: 'tab=2'
      )
      expect(described_class.clipboard(label: 'Copy code', clipboard_text: '1234')).to eq(
        type: 'clipboard',
        label: 'Copy code',
        clipboardText: '1234'
      )
    end

    it 'refuses an unknown datetime_picker mode and enforces postback byte/length limits' do
      expect { described_class.datetime_picker(label: 'Pick', data: 'd', mode: 'week') }.to raise_error(
        LineMessaging::ArgumentError,
        'mode: invalid'
      )
      expect { described_class.postback(label: 'Empty', data: '') }.to raise_error(
        LineMessaging::ArgumentError,
        'data: required'
      )
      expect { described_class.postback(label: 'Too big', data: 'a' * 301) }.to raise_error(
        LineMessaging::ArgumentError,
        'data: max_300_bytes'
      )
      expect { described_class.postback(label: 'Long', data: 'ok=1', display_text: 'x' * 301) }.to raise_error(
        LineMessaging::ArgumentError,
        'display_text: max_300'
      )
    end
  end

  describe LineMessaging::UI::QuickReply do
    it 'accepts wrapped items and enforces 1..13 items' do
      action = LineMessaging::UI::Actions.message(label: 'Hi', text: 'hi')
      wrapped = described_class.item(action:, image_url: 'https://example.com/i.png')

      expect(described_class.build(wrapped, action)).to eq(
        items: [
          { type: 'action', action:, imageUrl: 'https://example.com/i.png' },
          { type: 'action', action: }
        ]
      )

      expect { described_class.build }.to raise_error(LineMessaging::ArgumentError, 'items: empty')
      expect { described_class.build(Array.new(14, action)) }.to raise_error(LineMessaging::ArgumentError, 'items: max_13')
    end
  end

  describe LineMessaging::UI::Flex do
    it 'builds bubbles, carousels and Flex layout components with recursive camelCase keys' do
      bubble = described_class.bubble(
        size: 'mega',
        styles: { header: { background_color: '#FEF3C7', separator: false } },
        header: described_class.box(
          layout: 'vertical',
          background_color: '#FEF3C7',
          contents: [described_class.text('NOTICE', weight: 'bold', size: 'xs', wrap: false)]
        ),
        body: described_class.box(
          layout: 'vertical',
          spacing: 'sm',
          contents: [
            described_class.text(contents: [described_class.span('Bold', weight: 'bold')]),
            described_class.separator(margin: 'md'),
            described_class.box(
              layout: 'horizontal',
              contents: [
                described_class.icon('https://example.com/i.png'),
                described_class.filler(flex: 1)
              ]
            ),
            described_class.image(
              'https://example.com/img.png',
              aspect_ratio: '16:9',
              aspect_mode: 'cover'
            )
          ]
        ),
        footer: described_class.box(
          layout: 'vertical',
          contents: [
            described_class.button(
              style: 'primary',
              action: LineMessaging::UI::Actions.postback(label: 'OK', data: 'ok=1')
            )
          ]
        )
      )

      expect(bubble[:styles]).to eq(header: { backgroundColor: '#FEF3C7', separator: false })
      expect(bubble[:header][:backgroundColor]).to eq('#FEF3C7')
      expect(bubble[:header][:contents].first[:wrap]).to be(false)
      expect(bubble[:body][:contents].last[:aspectRatio]).to eq('16:9')
      expect(described_class.carousel(bubble)).to eq(type: 'carousel', contents: [bubble])
      expect(LineMessaging::UI.flex(alt_text: 'Notice', contents: bubble)).to eq(
        type: 'flex',
        altText: 'Notice',
        contents: bubble
      )
    end

    it 'refuses empty text nodes and carousels outside 1..12 bubbles' do
      bubble = described_class.bubble(body: described_class.box(layout: 'vertical', contents: []))

      expect { described_class.text }.to raise_error(LineMessaging::ArgumentError, 'text: required')
      expect { described_class.carousel([]) }.to raise_error(LineMessaging::ArgumentError, 'contents: empty')
      expect { described_class.carousel(Array.new(13, bubble)) }.to raise_error(LineMessaging::ArgumentError, 'contents: max_12')
      expect { LineMessaging::UI.flex(alt_text: '', contents: bubble) }.to raise_error(LineMessaging::ArgumentError, 'alt_text: required')
      expect { LineMessaging::UI.flex(alt_text: 'a' * 401, contents: bubble) }.to raise_error(LineMessaging::ArgumentError, 'alt_text: max_400')
    end

    it 'truncates text and arranges Flex items into equal-width grid rows with fillers' do
      expect(LineMessaging::UI.truncate("  hello   world\nagain ", 12)).to eq('hello world…')

      buttons = %w[A B C].map do |label|
        described_class.button(action: LineMessaging::UI::Actions.postback(label:, data: "v=#{label}"), flex: 1)
      end
      rows = described_class.grid(buttons, columns: 2, spacing: 'sm')

      expect(rows.size).to eq(2)
      expect(rows.first[:contents].size).to eq(2)
      expect(rows.last[:contents].last).to eq(type: 'filler', flex: 1)
      expect { described_class.grid(buttons, columns: 0) }.to raise_error(LineMessaging::ArgumentError, 'columns: positive')
    end
  end
end
