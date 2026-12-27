using Gtk4
include("Notebook.jl")
using .Notebook

function style(widget, class)
    add_css_class(widget, class)
    return widget
end

function button(action, caption, class, hint)
    b = style(GtkButton(caption; focus_on_click=false, tooltip_text=hint), class)
    signal_connect(action, b, "clicked")
    return b
end

function line_label(text, class)
    label = GtkLabel(text; xalign=0, hexpand=true, ellipsize=Gtk4.Pango.EllipsizeMode_END,
                    tooltip_text=text)
    return style(label, class)
end

function append_row!(insert, history, n, row)
    input = style(GtkBox(:h, 12), "input")
    push!(input, style(GtkLabel("In [$n]"), "prompt"), line_label(row.expression, "formula"),
          style(GtkLabel(string(row.mode)), "units"))

    value = decimal(row.value)
    full = exact(row.value)
    kind = row.value isa Float64 ? "Float64" : isinteger(row.value) ? "Integer" : "Rational"
    detail = isempty(full) ? string(row.value) : full
    hint = "Insert $(recall(n))  ·  $kind\n$(first(detail, 80))"
    length(detail) > 80 && (hint *= "…")
    output = style(GtkButton(; focus_on_click=false, tooltip_text=hint), "output")
    signal_connect(_ -> insert(recall(n)), output, "clicked")
    result = GtkBox(:h, 12)
    push!(result, style(GtkLabel("Out[$n]"), "prompt"))
    if !isempty(full) && full != value
        push!(result, line_label(full, "fraction"), style(GtkLabel("≈"), "approx"))
    end
    push!(result, style(GtkLabel(value; xalign=0, hexpand=true), "result"),
          style(GtkLabel(kind), "kind"))
    output[] = result
    push!(history, input, output)
end

const KEYS = [
    ("sin","sin(")   ("cos","cos(")   ("tan","tan(")   ("(","(") (")",")") ("xʸ","^") ("⌫","back")
    ("asin","asin(") ("acos","acos(") ("atan","atan(") ("7","7") ("8","8") ("9","9")  ("÷","÷")
    ("x²","square(") ("√x","sqrt(")   ("1/x","inv(")   ("4","4") ("5","5") ("6","6")  ("×","×")
    ("ln","ln(")     ("log₁₀","log10(") ("exp","exp(") ("1","1") ("2","2") ("3","3")  ("−","−")
    ("π","π")        ("e","e")        ("x!","!")       ("0","0") (".",".") ("Ans","Ans") ("+","+")
]

function activate_notebook(app)
    sheet = Sheet()
    win = GtkApplicationWindow(app, "Folio · Julia notebook";
                               default_width=564, default_height=680)
    push!(Gtk4.display(win), GtkCssProvider(read(joinpath(@__DIR__, "paper.css"), String)))
    page = style(GtkBox(:v, 0; width_request=500), "paper")
    win[] = page

    header = style(GtkBox(:h, 8), "masthead")
    mark = GtkLabel("")
    mark.use_markup = true
    mark.label = "<span foreground='#409554'>●</span><span foreground='#ca4744'>●</span><span foreground='#9160ba'>●</span>"
    title = GtkBox(:v; hexpand=true)
    push!(title, style(GtkLabel("Folio"; xalign=0), "title"),
          style(GtkLabel("JULIA NOTEBOOK"; xalign=0), "subtitle"))
    push!(header, mark, title)

    scroll = GtkScrolledWindow(; vexpand=true, min_content_height=164,
                               hscrollbar_policy=Gtk4.PolicyType_NEVER)
    history = style(GtkBox(:v), "history")
    scroll[] = history
    adj = Gtk4.G_.get_vadjustment(scroll)
    signal_connect(adj, "changed") do a
        a.value = max(0, a.upper - a.page_size)
    end

    editor = style(GtkBox(:h, 8), "editor")
    prompt = style(GtkLabel("In [1]"), "prompt")
    entry = GtkEntry(; hexpand=true, placeholder_text="Enter an expression", width_chars=8)
    status = style(GtkLabel(""; xalign=0), "status")
    function feedback!()
        if isempty(sheet.error)
            remove_css_class(status, "problem")
            status.label = sheet.committed ? "Type an operator to continue from Ans" :
                                           "Enter to run   ·   Esc to clear   ·   Click an output to reuse it"
        else
            add_css_class(status, "problem")
            status.label = sheet.error
        end
    end

    # Signals from our own writes must not turn a fresh commit into an edit.
    writing = Ref(false)
    function sync!(position=-1)
        writing[] = true
        try
            entry.text = sheet.draft
            Gtk4.G_.grab_focus_without_selecting(entry)
            Gtk4.G_.set_position(entry, position)
        finally
            writing[] = false
        end
        feedback!()
    end

    signal_connect(entry, "changed") do widget
        writing[] && return
        text = widget.text
        edit!(sheet, text)
        if sheet.draft != text
            # Prefix the buffer without replacing the text during a GTK edit.
            Gtk4.G_.insert_text(Gtk4.G_.get_buffer(entry), 0, "Ans", 3)
            Gtk4.G_.set_position(entry, -1)
        end
        feedback!()
    end

    function insert!(token)
        selected, a, b = Gtk4.G_.get_selection_bounds(entry)
        if !selected
            a = b = Gtk4.G_.get_position(entry)
        end
        if token == "back"
            !selected && (a = max(0, a - 1))
            token = ""
        end
        original = sheet.draft
        before, after = first(original, a), last(original, length(original)-b)
        if selected && endswith(token, "(")
            token *= last(first(original, b), b-a) * ")"
        end
        text = before * token * after
        updated = edit!(sheet, text)
        sync!(a + length(token) + length(updated) - length(text))
    end

    modes = style(GtkBox(:h, 0; valign=Gtk4.Align_CENTER), "modes")
    for mode in (DEG, RAD)
        choice = button(string(mode), "mode", mode == DEG ? "Degrees" : "Radians") do clicked
            sheet.mode = mode
            for other in modes
                remove_css_class(other, "chosen")
            end
            add_css_class(clicked, "chosen")
            Gtk4.G_.grab_focus_without_selecting(entry)
        end
        mode == DEG && add_css_class(choice, "chosen")
        push!(modes, choice)
    end
    push!(header, modes)

    welcome = style(GtkBox(:v, 9; valign=Gtk4.Align_CENTER, vexpand=true), "welcome")
    push!(welcome, style(GtkLabel("Try an expression"), "lead"))
    examples = GtkBox(:h, 8; halign=Gtk4.Align_CENTER)
    for example in ("1/3 × 7", "sqrt(2) / 2", "sin(30)^2")
        push!(examples, button(_ -> insert!(example), example, "sample", "Insert expression"))
    end
    push!(welcome, examples)
    push!(history, welcome)

    function evaluate!(_)
        if submit!(sheet)
            welcome.visible = false
            n = length(sheet.rows)
            append_row!(insert!, history, n, sheet.rows[n])
            prompt.label = "In [$(n+1)]"
            sync!()
        else
            feedback!()
            Gtk4.G_.grab_focus_without_selecting(entry)
        end
    end
    function erase!(_)
        clear!(sheet)
        sync!()
    end
    signal_connect(evaluate!, entry, "activate")
    push!(editor, prompt, entry, button(erase!, "Clear", "clear", "Clear input (Esc)"),
          button(evaluate!, "Run  =", "run", "Evaluate (Enter)"))

    keypad = style(GtkGrid(; column_homogeneous=true, row_homogeneous=true,
                            row_spacing=7, column_spacing=7), "keys")
    for r in axes(KEYS, 1), c in axes(KEYS, 2)
        caption, token = KEYS[r, c]
        class = c <= 3 ? "science" : c == 7 || r == 1 || token == "Ans" ? "operator" : "digit"
        hint = token == "back" ? "Backspace" : endswith(token, "(") && token != "(" ?
               "$(token)x)" : token
        keypad[c,r] = button(_ -> insert!(token), caption, class, hint)
    end

    keys = GtkEventControllerKey(win)
    signal_connect(keys, "key-pressed") do _, key, _, state
        if key == 0xff1b
            erase!(nothing)
            return true
        elseif key == UInt('q') && state & 4 != 0
            close(win)
            return true
        end
        return false
    end
    feedback!()
    push!(page, header, scroll, editor, status, keypad)
    show(win)
    Gtk4.G_.grab_focus_without_selecting(entry)
    return (;win, sheet, entry, keypad, status, history, modes, editor, scroll)
end

if abspath(PROGRAM_FILE) == @__FILE__
    app = GtkApplication()
    signal_connect(activate_notebook, app, :activate)
    Gtk4.run(app)
end
