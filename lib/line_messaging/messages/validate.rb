module LineMessaging
  module Messages
    # Validates message JSON against LINE without delivering anything to users.
    class Validate
      include Operation

      # @rbs (messages: ::Array[::Hash[::Symbol | ::String, untyped]], ?type: ::Symbol | ::String) -> ::Dry::Monads::Result[::Hash[::Symbol, untyped]]
      def call(messages:, type: :push)
        endpoint_type = type.to_s
        argument! type: :invalid unless VALIDATE_TYPES.include?(endpoint_type)

        Messages.validate_messages!(messages)

        Success(request(:post, "v2/bot/message/validate/#{endpoint_type}", { messages: }))
      end
    end
  end
end
