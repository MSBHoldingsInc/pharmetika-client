# frozen_string_literal: true

require 'pharmetika/resources/base'

module Pharmetika
  module Resources
    class Brands < Base
      BASE_PATH = '/brands'

      def list
        connection.get(BASE_PATH)
      end
    end
  end
end
