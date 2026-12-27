# frozen_string_literal: true

require_relative "lib/window"

app = Gtk::Application.new("org.museumofcoding.RubyReceipt", :non_unique)
app.signal_connect("activate") { Desk.new(app) }
exit app.run
