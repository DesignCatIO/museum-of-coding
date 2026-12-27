# frozen_string_literal: true

require "gtk4"
require_relative "roll"

class Desk
  SCIENCE = {
    "sin" => "sin(", "cos" => "cos(", "tan" => "tan(",
    "asin" => "asin(", "acos" => "acos(", "atan" => "atan(",
    "√x" => "sqrt(", "x²" => "square(", "1/x" => "inv(",
    "ln" => "ln(", "log₁₀" => "log10(", "exp" => "exp(",
    "(" => "(", ")" => ")", "π" => "π", "e" => "e", "x!" => "!", "xʸ" => "^"
  }.freeze
  KEYPAD = [
    %w[C ⌫ Ans ÷], %w[7 8 9 ×], %w[4 5 6 −], %w[1 2 3 +], ["0", nil, ".", "="]
  ].freeze

  attr_reader :window

  def initialize(application)
    @roll = Roll.new
    @window = Gtk::ApplicationWindow.new(application)
    @window.title = "Ruby Receipt"
    @window.set_default_size(530, 740)
    @window.set_size_request(460, 620)

    css = Gtk::CssProvider.new
    css.load_from_path(File.join(__dir__, "desk.css"))
    Gtk::StyleContext.add_provider_for_display(
      @window.display, css, Gtk::StyleProvider::PRIORITY_APPLICATION
    )

    @window.titlebar = header
    body = Gtk::Box.new(:vertical, 10)
    body.add_css_class("desk")
    @window.child = body
    body.append(paper)
    body.append(editor)
    body.append(science_keys)
    body.append(number_keys)
    @window.present
    refresh
  end

  private

  def label(text, style)
    Gtk::Label.new(text).tap { |widget| widget.add_css_class(style) }
  end

  def header
    bar = Gtk::HeaderBar.new
    bar.title_widget = label("Ruby Receipt", "brand")
    @counter = label("000", "count")
    @counter.tooltip_text = "Completed calculations"
    bar.pack_start(@counter)
    bar
  end

  def paper
    panel = Gtk::ScrolledWindow.new
    panel.add_css_class("paper")
    panel.set_policy(:never, :automatic)
    panel.min_content_height = 105
    panel.vexpand = true
    @lines = Gtk::Box.new(:vertical, 0)
    @empty = Gtk::Box.new(:vertical, 6)
    @empty.valign = :center
    @empty.vexpand = true
    @empty.append(label("Your receipt starts here", "empty"))
    @empty.append(label("Try   sin(30) + 2^3   then press Enter", "hint"))
    @lines.append(@empty)
    panel.child = @lines
    panel.vadjustment.signal_connect("changed") do |scroll|
      scroll.value = scroll.upper - scroll.page_size
    end
    panel
  end

  def editor
    box = Gtk::Box.new(:vertical, 5)
    line = Gtk::Box.new(:horizontal, 4)
    @status = label("", "status")
    @status.xalign = 0
    @status.hexpand = true
    @status.ellipsize = :end
    line.append(@status)
    @modes = {}
    %i[deg rad].each do |angle|
      button = Gtk::ToggleButton.new(label: angle.upcase.to_s)
      button.add_css_class("mode")
      button.group = @modes[:deg] if angle == :rad
      button.focus_on_click = false
      button.signal_connect("toggled") do
        if button.active?
          @roll.angle = angle
          @entry.grab_focus_without_selecting
        end
      end
      @modes[angle] = button
      line.append(button)
    end
    box.append(line)
    @entry = Gtk::Entry.new
    @entry.alignment = 1.0
    @entry.placeholder_text = "0"
    @entry.signal_connect("activate") { submit }
    @entry.signal_connect("changed") do
      unless @refreshing
        @roll.edit(@entry.text)
        status
      end
    end
    keys = Gtk::EventControllerKey.new
    keys.propagation_phase = :capture
    keys.signal_connect("key-pressed") do |_, key, _, mods|
      handle_key(key, mods)
    end
    @window.add_controller(keys)
    box.append(@entry)
    box
  end

  def handle_key(key, mods)
    if mods.control_mask?
      return false unless Gdk::Keyval.to_name(key) == "q"

      @window.close
    elsif mods.alt_mask?
      return false
    elsif Gdk::Keyval.to_name(key) == "Escape"
      clear
    elsif @entry.focus_child
      char = Gdk::Keyval.to_unicode(key).chr(Encoding::UTF_8)
      if char == "="
        submit
      elsif @roll.committed && %w[+ - * / ^ ! − × ÷].include?(char)
        insert(char)
      else
        return false
      end
    else
      return false
    end
    true
  end

  def grid
    Gtk::Grid.new.tap do |keys|
      keys.column_homogeneous = true
      keys.row_homogeneous = true
      keys.column_spacing = 7
      keys.row_spacing = 6
      keys.hexpand = true
    end
  end

  def action(text, style, &block)
    Gtk::Button.new(label: text).tap do |button|
      button.add_css_class(style)
      button.focus_on_click = false
      button.signal_connect("clicked", &block)
    end
  end

  def science_keys
    keys = grid
    SCIENCE.each_with_index do |(text, token), i|
      key = action(text, "science") { insert(token) }
      key.tooltip_text = token.end_with?("(") && token != "(" ? "#{token}x)" : token
      keys.attach(key, i % 6, i / 6, 1, 1)
    end
    keys
  end

  def number_keys
    keys = grid
    KEYPAD.each_with_index do |row, y|
      row.each_with_index do |text, x|
        next unless text

        style = case text
                when "=" then "total"
                when "C", "⌫", "Ans" then "edit"
                when /\d|\./ then "digit"
                else "operator"
                end
        key = action(text, style) do
          case text
          when "=" then submit
          when "C" then clear
          when "⌫" then erase
          else insert(text)
          end
        end
        keys.attach(key, x, y, text == "0" ? 2 : 1, 1)
      end
    end
    keys
  end

  def status
    @status.remove_css_class("problem")
    @status.text = format("Ans   %.13g", @roll.ans)
    @status.tooltip_text = @roll.ans.to_s
  end

  def refresh(position = -1)
    @refreshing = true
    @entry.text = @roll.input
    @entry.grab_focus_without_selecting
    @entry.position = position
    @entry.select_region(0, -1) if @roll.committed
    @modes.fetch(@roll.angle).active = true
    status
  ensure
    @refreshing = false
  end

  def insert(token)
    _, first, last = @entry.selection_bounds
    refresh(@roll.insert(token, first, last))
  end

  def erase
    selected, first, last = @entry.selection_bounds
    first -= 1 if !selected && first.positive?
    refresh(@roll.insert("", first, last))
  end

  def clear
    @roll.clear
    refresh
  end

  def submit
    row = @roll.commit
    print_line(row) if row
    refresh
  rescue Expression::Error => e
    @status.add_css_class("problem")
    @status.text = @status.tooltip_text = e.message
    @entry.grab_focus_without_selecting
  end

  def print_line(row)
    @empty.visible = false
    index = @roll.receipts.length
    @counter.text = format("%03d", index)
    line = Gtk::Box.new(:horizontal, 9)
    line.add_css_class("line")
    line.add_css_class("shade") if index.even?
    line.append(label("#{@counter.text}\n#{row.angle.upcase}", "stamp"))

    amounts = Gtk::Box.new(:vertical, 2)
    amounts.hexpand = true
    input = label(row.input, "formula")
    input.ellipsize = :middle
    input.tooltip_text = row.input
    output = label(row.display, "amount")
    output.tooltip_text = row.output.to_s
    [input, output].each do |value|
      value.selectable = true
      value.xalign = 1.0
      amounts.append(value)
    end
    line.append(amounts)
    recall = action("Edit", "reuse") do
      @roll.recall(row)
      refresh
    end
    recall.tooltip_text = "Restore the expression, angle and original Ans"
    line.append(recall)
    paste = action("Insert", "reuse") { insert(row.literal) }
    paste.tooltip_text = "Insert the full result at the cursor"
    line.append(paste)
    @lines.append(line)
  end
end
