require "../src/editor"

class Facets::Editor
  # Traverse the actual widget tree, including stock GTK decorations.
  private def widgets(root : Gtk::Widget) : Array(Gtk::Widget)
    result = [root] of Gtk::Widget
    child = root.first_child
    while child
      result.concat(widgets(child))
      child = child.next_sibling
    end
    result
  end

  private def check_layout
    widgets(@window).each do |widget|
      next unless widget.mapped
      next unless widget.is_a?(Gtk::Label)
      label = widget.text
      raise "Clipped #{label}" if widget.layout.is_ellipsized
      raise "Empty allocation for #{label}" if widget.width <= 0 || widget.height <= 0
    end
  end

  def verify
    GC.collect
    check_layout
    buttons = widgets(@window).compact_map(&.as?(Gtk::Button))
    sqrt = buttons.find! { |button| button.label == "√x" }
    fold = buttons.find! { |button| button.child.is_a?(Gtk::Box) && button.is_a?(Gtk::ToggleButton) }
    @entry.text = "3+6"
    @entry.select_region(0, -1)
    sqrt.clicked_signal.emit
    raise "Wrapping failed" unless @entry.text == "sqrt(3+6)"
    @entry.activate_signal.emit
    raise "Confirmation failed" unless @session.answer == 3
    @entry.text = "4..2"
    fold.clicked_signal.emit
    raise "Panel still visible" if @scientific.visible?
    @locate.clicked_signal.emit
    raise "Wrong selection" unless bounds == {2, 3}
    @entry.icon_press_signal.emit(:secondary)
    raise "Correction failed" unless @entry.text == "4.2" && @answer.text == "4.2"
    @entry.text = "sin(30)"
    rad = buttons.find! { |button| button.label == "RAD" }
    rad.clicked_signal.emit
    raise "Mode failed" unless @session.angle.rad? && @session.result.nil?
    @entry.activate_signal.emit
    raise "Wrong angle" unless (@session.answer - Math.sin(30.0)).abs < 1e-12
    clear
    fold.clicked_signal.emit
    sqrt.clicked_signal.emit
    raise "Missing editable pair" unless @entry.text == "sqrt()" && bounds == {5, 5}
    @entry.text = "-1.23456789012e-305"
    raise "Wrong long result" unless @answer.text == "-1.23456789012e-305"
    @window.set_default_size(1, 1)
  end

  def verify_minimum
    puts "Minimum window content #{@window.width} by #{@window.height}"
    check_layout
    raise "Unusable expression field" if @entry.width < 210
    raise "Missing focus" unless @entry.focus_child.try(&.has_focus?)
    @window.close
    puts "GTK checks passed"
  end
end

app = Gtk::Application.new("org.museum.FacetsTest", Gio::ApplicationFlags::NonUnique)
app.activate_signal.connect do
  editor = Facets::Editor.new(app)
  GLib.timeout(300.milliseconds) do
    editor.verify
    GLib.timeout(200.milliseconds) do
      editor.verify_minimum
      false
    end
    false
  end
end
exit app.run
