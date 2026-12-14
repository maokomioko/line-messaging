module LineMessaging
  module RichMenus
    module Default
      class Delete
        include Operation

        # @rbs () -> ::Dry::Monads::Result[::Hash[::Symbol, untyped]]
        def call
          Success(request(:delete, 'v2/bot/user/all/richmenu'))
        end
      end
    end
  end
end
