module Ai
  module Tools
    class CalculatorTool < RubyLLM::Tool
      description "Safely evaluate basic arithmetic expressions (+, -, *, /, parentheses) for rent or split calculations."
      parameter :expression, type: :string, description: "Arithmetic expression such as '12000 / 3' or '8500 + 1250'", required: true

      def execute(expression:)
        tokens = expression.to_s.scan(/\d+(?:\.\d+)?|[+\-*\/()]/)
        reconstructed = tokens.join
        cleaned_input = expression.to_s.gsub(/\s+/, "")
        if tokens.empty? || reconstructed != cleaned_input
          return { error: "Expression contains unsupported characters. Use numbers and +, -, *, /, ( ) only." }
        end

        result = SafeArithmeticParser.new(tokens).parse
        { expression: expression, result: result.round(4) }
      rescue ZeroDivisionError
        { error: "Division by zero is not allowed." }
      rescue StandardError
        { error: "Could not evaluate arithmetic expression." }
      end

      class SafeArithmeticParser
        def initialize(tokens)
          @tokens = tokens
          @pos = 0
        end

        def parse
          val = parse_expr
          raise "Unexpected token" if @pos < @tokens.length

          val
        end

        private

        def peek
          @tokens[@pos]
        end

        def consume
          tok = @tokens[@pos]
          @pos += 1
          tok
        end

        def parse_expr
          left = parse_term
          while %w[+ -].include?(peek)
            op = consume
            right = parse_term
            left = op == "+" ? left + right : left - right
          end
          left
        end

        def parse_term
          left = parse_factor
          while %w[* /].include?(peek)
            op = consume
            right = parse_factor
            if op == "*"
              left *= right
            else
              raise ZeroDivisionError if right.zero?

              left /= right
            end
          end
          left
        end

        def parse_factor
          tok = peek
          if tok == "("
            consume
            val = parse_expr
            raise "Missing closing parenthesis" unless consume == ")"

            val
          elsif tok == "-"
            consume
            -parse_factor
          elsif tok =~ /\A\d+(?:\.\d+)?\z/
            consume.to_f
          else
            raise "Unexpected token: #{tok}"
          end
        end
      end
    end
  end
end
