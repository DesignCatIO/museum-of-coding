fail = (reason) -> throw new RangeError reason

format = (x) ->
  rounded = Number x.toPrecision 12
  if Math.abs(rounded) >= 1e12 or 0 < Math.abs(rounded) < 1e-6
    # Rounding the largest finite double can overflow Number.
    [digits, exponent] = x.toExponential(11).split 'e'
    return "#{Number digits}e#{exponent}"
  String rounded

divide = (x, y) ->
  fail 'Division by zero' if y is 0
  x / y

binary = (op, x, y) ->
  switch op
    when '+' then x + y
    when '-' then x - y
    when '*' then x * y
    when '/' then divide x, y
    when '^'
      fail 'Undefined power' if x is 0 and y <= 0
      fail 'Real powers only' if x < 0 and not Number.isInteger y
      Math.pow x, y

trig = (op, x, degrees) ->
  quarter = if degrees then 90 else Math.PI / 2
  turns = x / quarter
  fail 'Angle too large' if Math.abs(turns) > 1e8
  n = Math.round turns
  if n is 0 and x is 0 or n isnt 0 and Math.abs(turns - n) <= 2 * Number.EPSILON * Math.abs(n)
    # Exact quadrant values also avoid near-zero divisors in subsequent steps.
    switch op
      when 'sin' then return [0, 1, 0, -1][n %% 4]
      when 'cos' then return [1, 0, -1, 0][n %% 4]
      when 'tan'
        fail 'Undefined tangent' if n % 2
        return 0
  Math[op](if degrees then (x % 360) * Math.PI / 180 else x)

unary = (op, x, degrees) ->
  switch op
    when 'square' then x * x
    when 'root' then Math.sqrt x
    when 'reciprocal' then divide 1, x
    when 'factorial'
      fail 'Use a whole number ≥ 0' unless x >= 0 and Number.isInteger x
      fail 'Overflow above 170!' if x > 170
      result = 1
      result *= i for i in [2..x] by 1
      result
    when 'ln', 'log'
      fail 'Use a positive number' if x <= 0
      if op is 'ln' then Math.log x else Math.log10 x
    when 'exp' then Math.exp x
    when 'sin', 'cos', 'tan' then trig op, x, degrees
    when 'asin', 'acos', 'atan'
      result = Math[op] x
      if degrees then result * 180 / Math.PI else result
    else throw new Error "Unknown key #{op}"

class Calculator
  constructor: ->
    @degrees = true
    @clear()

  clear: ->
    @pending = @error = null
    @accept 0

  # Commit only a successful result. Failed operations leave both operands intact.
  accept: (result) ->
    fail 'Outside real domain' if Number.isNaN result
    fail 'Overflow' unless Number.isFinite result
    @value = if result is 0 then 0 else result
    @entry = null
    @waiting = false
    @error = null

  readout: -> @entry ? format @value

  edit: (s) ->
    fail '15 digit limit' if s.replace(/\D/g, '').length > 15
    @accept Number s
    @entry = if @value is 0 then s.replace(/^-/, "") else s

  insert: (digit) ->
    s = if @error then '' else @entry ? ''
    if digit is '.'
      return if s.includes '.'
      s ||= '0'
    else
      s = s.replace /^(-?)0$/, '$1'
    @edit s + digit

  operate: (op) ->
    if @pending and not @waiting
      @accept binary @pending.op, @pending.left, @value
    if op is '='
      @pending = @entry = null
      @waiting = false
    else
      @pending = {op, left: @value}
      @entry = null
      @waiting = true

  press: (key) ->
    try
      return @insert key if /^[0-9.]$/.test key
      switch key
        when 'angle' then @degrees = not @degrees
        when 'AC' then @clear()
        when 'CE' then @accept 0
        when 'back'
          shorter = @entry?.slice 0, -1
          if shorter and shorter isnt '-' then @edit shorter else @accept 0
        when 'sign'
          if @entry? and @value isnt 0
            @edit if @entry.startsWith('-') then @entry.slice(1) else '-' + @entry
          else if @value isnt 0
            @accept -@value
        when 'pi' then @accept Math.PI
        when 'e' then @accept Math.E
        when '+', '-', '*', '/', '^', '='
          @operate key unless @error
        else @accept unary key, @value, @degrees
    catch err
      throw err unless err instanceof RangeError
      @error = err.message

module.exports = {Calculator, format}
