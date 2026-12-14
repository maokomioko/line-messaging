module LineMessaging
  module RichMenus
    class Index
      include Operation

      # @rbs () -> ::Dry::Monads::Result[::Array[::Hash[::Symbol, untyped]]]
      def call
        Success(Array(request(:get, 'v2/bot/richmenu/list')[:richmenus]))
      end
    end
  end
end
