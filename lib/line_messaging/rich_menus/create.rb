module LineMessaging
  module RichMenus
    class Create
      include Operation

      # @rbs (attributes: ::Hash[::Symbol | ::String, untyped]) -> ::Dry::Monads::Result[::Hash[::Symbol, untyped]]
      def call(attributes:)
        argument! attributes: :required unless attributes.is_a?(Hash) && attributes.any?

        Success(request(:post, 'v2/bot/richmenu', attributes))
      end
    end
  end
end
