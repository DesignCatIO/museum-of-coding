require "./editor"

app = Gtk::Application.new("org.museum.Facets", Gio::ApplicationFlags::NonUnique)
app.activate_signal.connect { Facets::Editor.new(app) }
exit app.run
