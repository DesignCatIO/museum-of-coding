# Invoked by gui.sh after it verifies its own Xvfb display.
using Test
include(joinpath(@__DIR__, "..", "src", "app.jl"))
const passed = Ref(false)
const G = Gtk4.G_

function exercise(gui)
    @testset "GTK layout, focus and editing" begin
        for r in 1:5, c in 1:7
            button = gui.keypad[c, r]
            label = G.get_child(button)
            @test G.get_width(label) >= G.measure(label, Gtk4.Orientation_HORIZONTAL, -1)[2]
            @test G.get_height(label) >= G.measure(label, Gtk4.Orientation_VERTICAL, -1)[2]
            @test G.get_width(button) >= 50
        end
        @test G.get_width(gui.entry) > 200
        @test G.get_width(gui.status) >= G.measure(gui.status, Gtk4.Orientation_HORIZONTAL, -1)[2]
        @test G.get_height(gui.scroll) >= 150
        @test G.is_ancestor(G.get_focus(gui.win), gui.entry)

        gui.entry.text = "π+2"
        G.select_region(gui.entry, 2, 3)
        signal_emit(gui.keypad[2, 3], :clicked, Nothing)
        @test gui.entry.text == "π+sqrt(2)"
        signal_emit(gui.entry, :activate, Nothing)
        @test gui.sheet.rows[end].value ≈ π + sqrt(2)
        signal_emit(gui.keypad[7, 2], :clicked, Nothing)
        @test gui.entry.text == "Ans÷"
        signal_emit(gui.keypad[7, 1], :clicked, Nothing)
        @test gui.entry.text == "Ans"
        gui.entry.text = "170!"
        signal_emit(gui.entry, :activate, Nothing)
        @test gui.sheet.rows[end].value == factorial(big(170))
        @test occursin("e+", decimal(gui.sheet.rows[end].value))
        gui.entry.text = "sqrt(-1)"
        signal_emit(gui.entry, :activate, Nothing)
        @test length(gui.sheet.rows) == 2
        @test gui.entry.text == "sqrt(-1)"
        @test occursin("nonnegative", gui.status.label)
    end
end

app = GtkApplication()
signal_connect(app, :activate) do application
    gui = activate_notebook(application)
    gui.win.default_width = 500
    gui.win.default_height = 606
    Gtk4.GLib.g_timeout_add(500) do
        try
            exercise(gui)
            passed[] = true
        finally
            close(gui.win)
        end
        false
    end
    nothing
end
Gtk4.run(app)
@assert passed[]
