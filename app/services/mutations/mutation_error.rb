module Mutations
  class MutationError < StandardError
    attr_reader :code, :details

    def initialize(message, code: nil, details: nil)
      super(message)
      @code = code
      @details = details
    end

    def as_json(*)
      return details if details
      return { code: code, message: message } if code

      message
    end
  end
end
