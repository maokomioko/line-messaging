module LineMessaging
  module RichMenus
    module Aliases
      class Index
        include Operation

        # @rbs () -> ::Dry::Monads::Result[::Array[::Hash[::Symbol, untyped]]]
        def call
          Success(Array(request(:get, 'v2/bot/richmenu/alias/list')[:aliases]))
        end
      end
    end
  end
end
