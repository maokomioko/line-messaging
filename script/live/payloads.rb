require 'zlib'

module Live
  module Payloads
    PNG_SIGNATURE = "\x89PNG\r\n\x1a\n".b
    WIDTH = 2500
    HEIGHT = 843
    UI = LineMessaging::UI
    FLEX = UI::Flex
    ACTIONS = UI::Actions
    private_constant :UI, :FLEX, :ACTIONS

    HELP_TEXT = <<~TEXT.chomp.freeze
      Live test commands:
      • help — show commands
      • flex — loading indicator + Flex card + QuickReply
      • carousel — 2-bubble Flex carousel
      • profile — Users::Profile::Show
      • quota — Quota::Show + Consumption
      • push — Push + duplicate retry_key (409) check
      • read — Chats::MarkAsRead (needs Chat mode on)
      • link — Users::LinkToken::Create
      • richmenu — create + upload PNG + link to you
      • richmenu clean — unlink + delete test rich menu
      • group — inspect group (send inside a group chat)
      • send any photo/video/audio/file — download via api-data.line.me
    TEXT

    extend self

    def flex_card(title: 'line-messaging-client Live Test')
      header = FLEX.box(layout: 'vertical', contents: [FLEX.text('LIVE TEST', weight: 'bold', size: 'xs', color: '#1D4ED8')])
      card = FLEX.bubble(header:, body: flex_body(title), footer: flex_footer)

      UI.flex(alt_text: title, contents: card, quick_reply: sample_quick_reply)
    end

    def flex_carousel
      bubbles = [carousel_bubble('Bubble 1 — Postback', 'postback=carousel_1'), carousel_bubble('Bubble 2 — Clipboard', 'postback=carousel_2')]

      UI.flex(alt_text: 'Live carousel test', contents: FLEX.carousel(*bubbles))
    end

    def rich_menu_attributes
      {
        size: { width: WIDTH, height: HEIGHT },
        selected: true,
        name: 'line-messaging-client live test',
        chatBarText: 'Live Test',
        areas: [
          { bounds: { x: 0, y: 0, width: 1250, height: HEIGHT }, action: ACTIONS.postback(label: 'Ping', data: 'live=richmenu_ping', display_text: 'Rich menu ping') },
          { bounds: { x: 1250, y: 0, width: 1250, height: HEIGHT }, action: ACTIONS.message(label: 'Clean', text: 'richmenu clean') }
        ]
      }
    end

    def rich_menu_png(width: WIDTH, height: HEIGHT)
      ihdr = [width, height, 8, 2, 0, 0, 0].pack('NNCCCCC')
      idat = Zlib::Deflate.deflate(scanline(width) * height, Zlib::BEST_COMPRESSION)

      PNG_SIGNATURE + png_chunk('IHDR', ihdr) + png_chunk('IDAT', idat) + png_chunk('IEND', ''.b)
    end

    private

    def sample_quick_reply
      UI::QuickReply.build(
        ACTIONS.message(label: 'Help', text: 'help'), ACTIONS.camera(label: 'Camera'),
        ACTIONS.camera_roll(label: 'Photo'), ACTIONS.location(label: 'Location')
      )
    end

    def flex_body(title)
      contents = [
        FLEX.text(title, weight: 'bold', size: 'lg', wrap: true),
        FLEX.text('Tap any button below to test interactive actions.', size: 'sm', color: '#4B5563', wrap: true)
      ]
      FLEX.box(layout: 'vertical', spacing: 'sm', contents:)
    end

    def flex_footer
      contents = [
        FLEX.button(style: 'primary', action: ACTIONS.postback(label: 'Postback ping', data: 'live=ping', display_text: 'Ping!')),
        FLEX.button(style: 'secondary', action: ACTIONS.datetime_picker(label: 'Pick time', data: 'live=time', mode: 'time')),
        FLEX.button(style: 'link', action: ACTIONS.clipboard(label: 'Copy test code', clipboard_text: 'LINE-LIVE-OK'))
      ]
      FLEX.box(layout: 'vertical', spacing: 'sm', contents:)
    end

    def carousel_bubble(heading, data)
      contents = [
        FLEX.text(heading, weight: 'bold', size: 'md', wrap: true),
        FLEX.separator,
        FLEX.text(contents: [FLEX.span('Status: ', color: '#6B7280'), FLEX.span('OK', weight: 'bold', color: '#059669')])
      ]
      footer = FLEX.box(layout: 'vertical', contents: [FLEX.button(style: 'primary', action: ACTIONS.postback(label: 'Select', data:))])
      FLEX.bubble(body: FLEX.box(layout: 'vertical', spacing: 'sm', contents:), footer:)
    end

    def scanline(width)
      left = (width - 4) / 2
      "\x00".b + ("\x1E\x3A\x8A".b * left) + ("\xF8\xFA\xFC".b * 4) + ("\x33\x41\x55".b * (width - 4 - left))
    end

    def png_chunk(type, data)
      chunk_type = type.b
      [data.bytesize].pack('N') + chunk_type + data + [Zlib.crc32(chunk_type + data)].pack('N')
    end
  end
end
