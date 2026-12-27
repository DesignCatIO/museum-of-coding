# frozen_string_literal: true

require_relative "expression"

Receipt = Data.define(:input, :output, :angle, :ans) do
  def display
    format("%.13g", output)
  end

  # Float#to_s round-trips. Parentheses preserve the sign under powers.
  def literal
    digits = output.to_s.delete_suffix(".0")
    output.negative? ? "(#{digits})" : digits
  end
end

class Roll
  attr_reader :input, :ans, :committed, :receipts
  attr_accessor :angle

  def initialize
    @receipts = []
    @angle = :deg
    clear
  end

  def clear
    @ans = @receipts.last&.output || 0.0
    edit("")
  end

  def edit(input)
    @committed = false
    @input = input.dup.freeze
  end

  def recall(row)
    @angle = row.angle
    @ans = row.ans
    edit(row.input)
  end

  def insert(token, first = @input.size, last = first)
    if @committed
      prefix = %w[+ - − * × / ÷ ^ !].include?(token) ? "Ans" : ""
      edit(prefix + token)
      @input.length
    else
      edit(@input[0...first] + token + @input[last..])
      first + token.length
    end
  end

  def commit
    return if @committed

    output = Expression.new(@input, angle: @angle, ans: @ans).calculate
    row = Receipt.new(@input, output, @angle, @ans)
    @receipts << row
    @ans = output
    @input = row.display.freeze
    @committed = true
    row
  end
end
