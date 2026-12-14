module LineMessaging
  module RichMenus
    module Default
      class Show
        include Operation

        # @rbs () -> ::Dry::Monads::Result[::Hash[::Symbol, untyped]]
        def call
          Success(request(:get, 'v2/bot/user/all/richmenu'))
        end
      end
    end
  end
end
