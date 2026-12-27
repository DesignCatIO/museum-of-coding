require "gtk4"
require "./session"

class Facets::Editor
  @window : Gtk::ApplicationWindow
  @session = Session.new
  @entry = Gtk::Entry.new
  @answer = Gtk::Label.new("0")
  @feedback = Gtk::Label.new("")
  @locate = Gtk::Button.new_with_label("Select")
  @scientific = Gtk::Grid.new

  def initialize(app : Gtk::Application)
    css = Gtk::CssProvider.new
    css.load_from_string({{ read_file("#{__DIR__}/style.css") }})
    Gtk::StyleContext.add_provider_for_display(Gdk::Display.default.not_nil!, css, 600_u32)

    @window = Gtk::ApplicationWindow.new(app)
    @window.title = "Facets"
    @window.set_default_size(430, -1)
    @window.titlebar = header
    content = Gtk::Box.new(:vertical, 10)
    content.add_css_class("facets")
    content.append(readout)
    content.append(fold)
    content.append(science_keys)
    content.append(Gtk::Separator.new(:horizontal))
    content.append(keypad)
    @window.child = content
    connect_input
    refresh
    @window.present
    @entry.grab_focus_without_selecting
  end

  private def header
    header = Gtk::HeaderBar.new
    modes = Gtk::Box.new(:horizontal, 0)
    modes.add_css_class("linked")
    deg = Gtk::ToggleButton.new_with_label("DEG")
    rad = Gtk::ToggleButton.new_with_label("RAD")
    rad.group = deg
    deg.active = true
    {deg, rad}.each do |button|
      button.focus_on_click = false
      button.toggled_signal.connect do
        if button.active?
          @session.angle = button == deg ? Angle::Deg : Angle::Rad
          refresh
          @entry.grab_focus_without_selecting
        end
      end
      modes.append(button)
    end
    header.pack_start(modes)
    header
  end

  private def readout
    display = Gtk::Box.new(:vertical, 6)
    display.add_css_class("readout")
    @entry.placeholder_text = "Expression"
    @entry.set_icon_from_icon_name(:secondary, "edit-clear-symbolic")
    @entry.set_icon_tooltip_text(:secondary, "Delete selection or previous character")
    @entry.icon_press_signal.connect { backspace }
    display.append(@entry)
    @answer.xalign = 1.0_f32
    @answer.selectable = true
    @answer.add_css_class("answer")
    @answer.set_size_request(-1, 51)
    display.append(@answer)
    row = Gtk::Box.new(:horizontal, 6)
    row.set_size_request(-1, 27)
    @feedback.add_css_class("feedback")
    @feedback.hexpand = true
    @feedback.xalign = 0.0_f32
    @feedback.ellipsize = :end
    row.append(@feedback)
    @locate.focus_on_click = false
    @locate.clicked_signal.connect { select_problem }
    row.append(@locate)
    display.append(row)
    display
  end

  private def fold
    toggle = Gtk::ToggleButton.new
    toggle.focus_on_click = false
    toggle.add_css_class("flat")
    row = Gtk::Box.new(:horizontal, 8)
    icon = Gtk::Image.new_from_icon_name("pan-down-symbolic")
    row.append(icon)
    row.append(Gtk::Label.new("Scientific"))
    toggle.child = row
    toggle.active = true
    toggle.toggled_signal.connect do
      @scientific.visible = toggle.active?
      icon.icon_name = toggle.active? ? "pan-down-symbolic" : "pan-end-symbolic"
      @entry.grab_focus_without_selecting
    end
    toggle
  end

  private def configure(grid)
    grid.column_homogeneous = true
    grid.row_homogeneous = true
    grid.row_spacing = 7_u32
    grid.column_spacing = 7_u32
  end

  private def key(grid, index, label, style, &action : ->)
    button = Gtk::Button.new_with_label(label)
    button.focus_on_click = false
    button.add_css_class(style)
    button.clicked_signal.connect(action)
    grid.attach(button, index % 4, index // 4, 1, 1)
    button
  end

  private def science_keys
    configure(@scientific)
    {
      {"sin", "sin()"}, {"cos", "cos()"}, {"tan", "tan()"}, {"π", "π"},
      {"asin", "asin()"}, {"acos", "acos()"}, {"atan", "atan()"}, {"e", "e"},
      {"x²", "sq()"}, {"√x", "sqrt()"}, {"xʸ", "^"}, {"x!", "fact()"},
      {"ln", "ln()"}, {"log₁₀", "log10()"}, {"exp", "exp()"}, {"1/x", "inv()"},
    }.each_with_index do |pair, index|
      label, expression = pair
      button = key(@scientific, index, label, "function") { insert(expression) }
      button.tooltip_text = expression.ends_with?("()") ? "Wrap selection in #{expression}" : expression
    end
    @scientific
  end

  private def keypad
    grid = Gtk::Grid.new
    configure(grid)
    grid.vexpand = true
    %w(C ( ) ÷ 7 8 9 × 4 5 6 − 1 2 3 + 0 . Ans =).each_with_index do |label, index|
      style = case label
              when "C"                then "clear"
              when "="                then "equals"
              when "÷", "×", "−", "+" then "operation"
              else                         "number"
              end
      key(grid, index, label, style) do
        case label
        when "C" then clear
        when "=" then confirm
        else          insert(label)
        end
      end
    end
    grid
  end

  private def connect_input
    @entry.changed_signal.connect do
      @session.edit(@entry.text)
      refresh
    end
    @entry.activate_signal.connect { confirm }

    # Only intercept calculator shortcuts and the first keystroke after "=".
    keys = Gtk::EventControllerKey.new
    keys.propagation_phase = :capture
    keys.key_pressed_signal.connect do |key, _, modifiers|
      if modifiers.control_mask? || modifiers.alt_mask? || modifiers.super_mask?
        false
      elsif key == Gdk::KEY_Escape
        clear
        true
      elsif key == Gdk::KEY_equal || key == Gdk::KEY_KP_Equal
        confirm
        true
      elsif @session.committed? && (char = Gdk.keyval_to_unicode(key).chr).printable?
        insert(char.to_s)
        true
      else
        false
      end
    end
    @entry.add_controller(keys)
  end

  private def refresh
    text = @session.display
    @answer.markup = text.size > 12 ? %(<span size="65%">#{text}</span>) : text
    @locate.visible = false
    @feedback.remove_css_class("problem")
    if (issue = @session.result).is_a?(Issue)
      @feedback.add_css_class("problem")
      @feedback.text = "#{issue.message} · #{issue.start + 1}"
      @locate.visible = true
    elsif @session.committed?
      @feedback.text = "Saved to Ans"
    elsif @session.source.empty?
      @feedback.text = "Enter an expression"
    elsif @session.result.nil?
      @feedback.text = "Angle changed · press Enter"
    else
      @feedback.text = "Preview · Enter saves to Ans"
    end
    @feedback.tooltip_text = @feedback.text
  end

  private def bounds
    a, b = @entry.cursor_position, @entry.selection_bound
    a <= b ? {a, b} : {b, a}
  end

  private def backspace
    a, b = bounds
    a -= 1 if a == b && a > 0
    @entry.delete_text(a, b)
    @entry.position = a
    @entry.grab_focus_without_selecting
  end

  private def insert(key)
    edit = @session.insert(key, *bounds)
    @entry.delete_text(edit.start, edit.finish) if edit.start != edit.finish
    # The generated GtkEditable wrapper drops the inout pointer on GTK 4.24.
    position = edit.start
    LibGtk.gtk_editable_insert_text(@entry, edit.replacement, -1, pointerof(position))
    @entry.position = edit.caret
    @entry.grab_focus_without_selecting
  end

  private def clear
    @entry.delete_text(0, -1)
    @entry.grab_focus_without_selecting
  end

  private def confirm
    @session.confirm
    refresh
    if @session.committed?
      @entry.position = -1
      @entry.grab_focus_without_selecting
    else
      select_problem
    end
  end

  private def select_problem
    @entry.grab_focus_without_selecting
    if (issue = @session.result).is_a?(Issue)
      @entry.select_region(issue.start, issue.finish)
    end
  end
end
