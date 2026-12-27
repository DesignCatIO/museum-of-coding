# frozen_string_literal: true

abort "Use test/gui.sh" unless ENV["RUBY_RECEIPT_XVFB_PID"] && ENV["GDK_BACKEND"] == "x11"

require_relative "../lib/window"

# Use real key and pointer events on this application's private X11 surface.
class TestDesk
  def initialize(app)
    @window = Desk.new(app).window
    @paper, @editor, @science, @numbers = @window.child.children
    @entry = @editor.last_child
    @status = @editor.first_child.first_child
    @lines = @paper.child.child
    @id = @window.surface.xid.to_s
    @steps = Fiber.new { exercise }
  end

  def run
    GLib::Timeout.add(110) do
      @steps.resume
      @steps.alive?
    rescue StandardError => e
      warn e.full_message
      @window.close
      exit 1
    end
  end

  def x11(*args)
    raise "xdotool failed" unless system("xdotool", *args)
  end

  def type(*keys)
    x11("windowfocus", "--sync", @id, "key", "--delay", "13", *keys)
    Fiber.yield
  end

  def click(text, parent = nil)
    buttons = parent ? parent.children : @numbers.children + @science.children + @editor.first_child.children
    button = buttons.find { |b| b.is_a?(Gtk::Button) && b.label == text }
    raise "Missing button #{text}" unless button

    valid, rect = button.compute_bounds(@window)
    raise unless valid

    x = (rect.x + rect.width / 2).to_i
    y = (rect.y + rect.height / 2).to_i
    x11("mousemove", "--window", @id, x.to_s, y.to_s, "click", "1")
    Fiber.yield
  end

  def check(text)
    raise "Expected #{text.inspect}, got #{@entry.text.inspect}" unless @entry.text == text
    raise "Lost entry focus" unless @window.focus == @entry.focus_child && @entry.focus_child
  end

  def layout
    raise if @paper.height < 95 || @entry.width < 360
    raise unless @science.children.size == 18 && @numbers.children.size == 19

    (@science.children + @numbers.children).each do |key|
      raise "Key too small for #{key.label}" if key.width < 34 || key.height < 23
      raise "Clipped #{key.label}" if key.child.layout.pixel_size.first > key.width
    end
    puts "Layout #{@window.width}x#{@window.height}, paper #{@paper.width}x#{@paper.height}"
  end

  def exercise
    layout
    check("")
    type("5", "Return")
    check("5")
    type("asterisk", "2", "Return")
    check("10")
    type("1", "0", "0", "Return")
    check("100")
    raise unless @lines.children.size == 4

    middle = @lines.children[2]
    raise unless middle.children[1].children.all?(&:selectable?)
    click("RAD")
    click("Edit", middle)
    check("Ans*2")
    raise unless @status.text.end_with?("5") && @editor.first_child.children[1].active?

    type("Return")
    check("10")
    click("3")
    click("+")
    click("Insert", middle)
    check("3+10")
    click("=")
    check("13")
    type("slash", "0", "Return")
    check("Ans/0")
    raise unless @status.has_css_class?("problem")

    type("BackSpace", "2", "Return")
    check("6.5")
    type("Escape")
    click("sin")
    click("3")
    click("0")
    click(")")
    click("=")
    check("0.5")
    click("RAD")
    click("cos")
    click("π")
    click(")")
    click("=")
    check("-1")
    click("C")
    type("1", "2", "3", "Left")
    click("⌫")
    check("13")
    type("equal")
    check("13")

    @window.set_default_size(1, 1)
    35.times do |i|
      @entry.text = "#{i}+1"
      @entry.signal_emit("activate")
    end
    Fiber.yield
    Fiber.yield
    layout
    check("35")
    scroll = @paper.vadjustment
    raise "Receipt did not follow last line" unless scroll.value.positive? &&
                                                   (scroll.upper - scroll.page_size - scroll.value).abs < 1
    puts "Receipt, keyboard, pointer, focus and scrolling checks passed"
    @window.close
  end
end

app = Gtk::Application.new
app.signal_connect("activate") { TestDesk.new(app).run }
exit app.run
