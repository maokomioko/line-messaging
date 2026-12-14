module LineMessaging
  module RichMenus
    class Validate
      include Operation

      # @rbs (attributes: ::Hash[::Symbol | ::String, untyped]) -> ::Dry::Monads::Result[::Hash[::Symbol, untyped]]
      def call(attributes:)
        argument! attributes: :required unless attributes.is_a?(Hash) && attributes.any?

        Success(request(:post, 'v2/bot/richmenu/validate', attributes))
      end
    end
  end
end
