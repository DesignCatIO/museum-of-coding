# frozen_string_literal: true

require_relative "../lib/roll"

roll = Roll.new
roll.insert("5")
first = roll.commit
raise unless first.ans.zero? && first.frozen? && first.input.frozen?
raise unless roll.insert("*") == 4 && roll.input == "Ans*"
roll.insert("2")
middle = roll.commit
roll.angle = :rad
roll.insert("100")
raise unless roll.commit.output == 100
roll.recall(middle)
raise unless roll.angle == :deg && roll.ans == 5 && roll.input == "Ans*2"
raise unless roll.commit.output == 10
roll.insert("1+")
roll.insert(middle.literal)
raise unless roll.commit.output == 11

["1/0", "log(-2)", "exp(1000)", "1..2"].each do |bad|
  roll.edit(bad)
  begin
    roll.commit
    raise "Accepted #{bad}"
  rescue Expression::Error
    raise unless roll.ans == 11 && roll.input == bad && roll.receipts.size == 5
  end
end
roll.edit("Ans-11")
zero = roll.commit
roll.insert("-")
roll.insert("3")
negative = roll.commit
roll.edit("Ans^2")
square = roll.commit
[zero, negative, square].each do |row|
  roll.recall(row)
  raise unless roll.commit.output == row.output

  roll.edit("4+0^2")
  cursor = roll.insert(row.literal, 2, 3)
  raise unless cursor == 2 + row.literal.length && roll.commit.output == 4 + row.output**2
end
roll.recall(negative)
raise unless roll.ans.zero?
roll.clear
raise unless roll.ans == 85 && roll.input.empty?

roll.edit("1/3")
third = roll.commit
raise if third.display.to_f == third.output
raise unless roll.commit.nil?
roll.insert("*")
roll.insert("3")
raise unless roll.commit.output == 1
roll.edit("3*")
roll.insert(third.literal)
raise unless roll.commit.output == 1
puts "Roll checks passed"
