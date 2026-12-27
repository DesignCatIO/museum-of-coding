require "spec"
require "../src/session"

include Facets

describe Session do
  it "wraps text or leaves the caret inside the pair" do
    session = Session.new
    session.edit("π+3+6")
    session.insert("sqrt()", 2, 5).should eq(Edit.new(2, 5, "sqrt(3+6)", 11))
    session.insert("sin()", 2, 2).should eq(Edit.new(2, 2, "sin()", 6))
  end

  it "keeps the last answer through failed calculations" do
    session = Session.new
    session.edit("3+6")
    session.confirm
    ["4..2", "1/0", "sqrt(-1)", "1e309"].each do |invalid|
      session.edit(invalid)
      session.confirm
      session.result.should be_a(Issue)
      session.display.should eq("—")
      session.source.should eq(invalid)
      session.answer.should eq(9)
      session.committed?.should be_false
    end
    session.edit("sqrt(Ans)")
    session.confirm
    session.answer.should eq(3)
  end

  it "retains precision and handles continuation without reapplying Ans on another Enter" do
    session = Session.new
    session.edit("1/3")
    session.display.should eq("0.333333333333")
    session.answer.should eq(0)
    session.confirm
    session.insert("×", 3, 3).should eq(Edit.new(0, 3, "Ans×", 4))
    session.insert("8", 3, 3).should eq(Edit.new(0, 3, "8", 1))
    session.insert("sqrt()", 3, 3).replacement.should eq("sqrt(Ans)")
    session.insert("5", 1, 2).should eq(Edit.new(1, 2, "5", 2))
    session.edit("Ans×3")
    session.confirm
    session.confirm
    session.answer.should eq(1)
    session.edit("")
    session.answer.should eq(1)
  end

  it "invalidates a preview on mode change until confirmation or editing" do
    session = Session.new
    session.edit("sin(30)")
    session.confirm
    session.angle = :rad
    session.result.should be_nil
    session.answer.should be_close(0.5, 1e-12)
    session.confirm
    session.answer.should be_close(Math.sin(30.0), 1e-12)
  end

  it "keeps long results compact and zero unsigned" do
    session = Session.new
    session.edit("1e200")
    session.display.should eq("1e+200")
    session.edit("-0")
    session.display.should eq("0")
  end
end
