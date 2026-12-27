require "./calculator"

module Facets
  # Replace [start, finish) and restore a character-indexed caret.
  record Edit, start : Int32, finish : Int32, replacement : String, caret : Int32

  class Session
    getter source = ""
    getter answer = 0.0
    getter angle = Angle::Deg
    getter? committed = false
    getter result : Result? = nil

    def edit(@source : String)
      @committed = false
      @result = @source.empty? ? nil : Calculator.evaluate(@source, @angle, @answer)
    end

    def angle=(angle : Angle)
      return if angle == @angle
      @angle = angle
      @committed = false
      @result = nil
    end

    def confirm
      return if @committed || @source.empty?
      value = Calculator.evaluate(@source, @angle, @answer)
      @result = value
      if value.is_a?(Float64)
        @answer = value
        @committed = true
      end
    end

    def display : String
      case value = @result
      when Float64 then "%.12g" % value
      when Issue   then "—"
      else              @source.empty? ? "0" : "—"
      end
    end

    def insert(key : String, start : Int32, finish : Int32) : Edit
      wrapping = key.ends_with?("()")
      selected = @source[start...finish]
      if @committed && start == finish && finish == @source.size
        start = 0
        if wrapping
          selected = "Ans"
        elsif key.in?("+", "-", "−", "*", "×", "/", "÷", "^", "!")
          key = "Ans" + key
        end
      end

      if wrapping
        key = key.rchop + selected + ")"
      end
      caret = start + key.size
      caret -= 1 if wrapping && selected.empty?
      Edit.new(start, finish, key, caret)
    end
  end
end
