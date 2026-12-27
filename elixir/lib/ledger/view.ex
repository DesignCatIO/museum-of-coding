defmodule Ledger.View do
  @moduledoc "Two native panels share one frame. The receipt strip keeps a fixed width."
  alias Ledger.{Math, Session}

  # Constants from wx/include/wx.hrl
  @vertical 8
  @horizontal 4
  @expand 8192
  @all 240
  @center_vertical 2048
  @reserve 2
  @align_right 512
  @process_enter 1024
  @no_resize 1
  @ellipsis 16
  @exact_fit 1

  @ink {46, 30, 68}
  @accent {99, 56, 158}
  @mist {246, 244, 250}
  @paper {255, 255, 255}
  @lavender {212, 191, 250}
  @warning {163, 28, 51}

  @science [
    {"sin", "sin("},
    {"cos", "cos("},
    {"tan", "tan("},
    {"x²", "sq("},
    {"√x", "sqrt("},
    {"1/x", "inv("},
    {"asin", "asin("},
    {"acos", "acos("},
    {"atan", "atan("},
    {"ln", "ln("},
    {"log₁₀", "log10("},
    {"eˣ", "exp("},
    {"(", "("},
    {")", ")"},
    {"π", "π"},
    {"e", "e"},
    {"x!", "fact("},
    {"xʸ", "^"}
  ]

  @keys [
    "7",
    "8",
    "9",
    "÷",
    {"CE", :clear},
    "4",
    "5",
    "6",
    "×",
    {"⌫", :backspace},
    "1",
    "2",
    "3",
    "−",
    "Ans",
    "0",
    ".",
    "E",
    "+",
    {"=", :commit}
  ]

  def new(root) do
    frame = :wxFrame.new(root, -1, "Ledger · Elixir")
    :wxFrame.connect(frame, :close_window, userData: :close)
    shortcuts(frame)

    layout = :wxBoxSizer.new(@horizontal)
    {strip, receipts} = history(frame)
    {desk, controls} = keypad(frame)
    add(layout, strip)
    add(layout, desk, 1)
    :wxFrame.setSizer(frame, layout)
    :wxSizer.setSizeHints(layout, frame)
    :wxFrame.center(frame)
    Map.merge(controls, %{frame: frame, receipts: receipts})
  end

  defp shortcuts(frame) do
    entries =
      for {flags, key, id, action} <- [{0, 27, 910, :clear}, {2, ?Q, 911, :quit}] do
        :wxFrame.connect(frame, :command_menu_selected, id: id, userData: action)
        :wxAcceleratorEntry.new(flags: flags, keyCode: key, cmd: id)
      end

    table = :wxAcceleratorTable.new(length(entries), entries)
    :wxFrame.setAcceleratorTable(frame, table)
    Enum.each(entries, &:wxAcceleratorEntry.destroy/1)
    :wxAcceleratorTable.destroy(table)
  end

  defp history(frame) do
    {panel, column} = panel(frame, @ink, 18)
    add(column, label(panel, "|> Ledger", 19, @paper, 700))
    gap(column, 20)
    add(column, label(panel, "RECEIPTS", 10, @lavender, 700))
    gap(column, 8)

    rows =
      for index <- 0..(Session.capacity() - 1) do
        row = :wxBoxSizer.new(@vertical)
        line = :wxBoxSizer.new(@horizontal)
        caption = label(panel, "", 10, @lavender, 400, @no_resize + @ellipsis)
        :wxWindow.setMinSize(caption, {142, 22})
        recall = button(panel, "↩", {:receipt, index}, 11, 400)
        :wxWindow.setMinSize(recall, {44, 34})
        :wxWindow.hide(recall)
        :wxSizer.add(line, caption, proportion: 1, flag: @center_vertical)
        :wxSizer.add(line, recall, flag: @center_vertical + @reserve)
        add(row, line)
        value = label(panel, "", 12, @paper, 700, @no_resize + @ellipsis)
        :wxWindow.setMinSize(value, {196, 26})
        add(row, value)
        add(column, row, 1)
        {caption, value, recall}
      end

    add(column, label(panel, "ELIXIR   /   OTP", 9, @lavender, 700))
    {panel, rows}
  end

  defp keypad(frame) do
    {panel, column} = panel(frame, @mist, 18)
    toolbar = :wxBoxSizer.new(@horizontal)
    message = label(panel, "", 11, @accent, 700, @no_resize + @ellipsis)
    :wxWindow.setMinSize(message, {369, 26})
    :wxSizer.add(toolbar, message, proportion: 1, flag: @center_vertical)
    mode = button(panel, "DEG  ⇄", :toggle, 11, 700)
    :wxWindow.setMinSize(mode, {92, 36})
    add(toolbar, mode)
    add(column, toolbar)
    gap(column, 9)

    input = :wxTextCtrl.new(panel, -1, style: @process_enter + @align_right)
    font(input, 16, 400)
    :wxTextCtrl.setMinSize(input, {461, 46})
    :wxTextCtrl.setToolTip(input, "Enter to calculate · Esc to clear · Ctrl+Q to close")
    # Select before GTK accepts the next keystroke, even when a second
    # expression is typed faster than the window can repaint.
    owner = self()

    :wxTextCtrl.connect(input, :command_text_enter,
      callback: fn {:wx, _, _, _, {:wxCommand, _, text, _, _}}, _ ->
        :wxTextCtrl.setSelection(input, -1, -1)
        send(owner, {:enter, List.to_string(text)})
      end
    )

    :wxTextCtrl.connect(input, :command_text_updated, userData: :edit)
    add(column, input)
    gap(column, 6)

    result = label(panel, "0", 26, @ink, 700, @no_resize + @align_right)
    :wxWindow.setMinSize(result, {461, 54})
    add(column, result)
    gap(column, 8)

    science = :wxGridSizer.new(6, gap: {6, 6})

    for {text, token} <- @science do
      key = button(panel, text, {:write, token}, 11, 400)
      :wxWindow.setMinSize(key, {74, 39})
      add(science, key)
    end

    add(column, science, 3)
    gap(column, 15)

    numbers = :wxGridSizer.new(5, gap: {6, 6})

    for item <- @keys do
      {text, action} = if is_tuple(item), do: item, else: {item, {:write, item}}

      {size, weight} =
        cond do
          text in ["Ans", "CE", "E"] -> {12, 700}
          text in ["÷", "×", "−", "+", "="] -> {18, 700}
          true -> {15, 400}
        end

      key = button(panel, text, action, size, weight)
      :wxWindow.setMinSize(key, {88, 50})
      if text == "=", do: :wxButton.setDefault(key)
      add(numbers, key)
    end

    add(column, numbers, 5)
    {panel, %{input: input, result: result, message: message, mode: mode}}
  end

  defp panel(frame, color, margin) do
    panel = :wxPanel.new(frame)
    :wxWindow.setBackgroundColour(panel, color)
    column = :wxBoxSizer.new(@vertical)
    wrapper = :wxBoxSizer.new(@vertical)
    :wxSizer.add(wrapper, column, proportion: 1, flag: @all + @expand, border: margin)
    :wxPanel.setSizer(panel, wrapper)
    {panel, column}
  end

  defp label(panel, text, size, color, weight, style \\ 0) do
    control = :wxStaticText.new(panel, -1, text, style: style)
    :wxWindow.setForegroundColour(control, color)
    font(control, size, weight)
    control
  end

  defp button(panel, text, action, size, weight) do
    key = :wxButton.new(panel, -1, label: text, style: @exact_fit)
    font(key, size, weight)
    :wxButton.connect(key, :command_button_clicked, userData: action)

    tip =
      case action do
        :toggle -> "Switch between degrees and radians"
        :clear -> "Clear expression (Esc)"
        :backspace -> "Delete selection or previous character"
        :commit -> "Calculate (Enter)"
        {:receipt, _} -> "Recall this answer"
        {:write, "E"} -> "Scientific notation, e.g. 2E-3"
        {:write, token} -> "Insert " <> token
      end

    :wxWindow.setToolTip(key, tip)
    key
  end

  defp font(control, size, weight) do
    font = :wxFont.new(size, 74, 90, weight)
    :wxWindow.setFont(control, font)
    :wxFont.destroy(font)
  end

  defp add(sizer, item, proportion \\ 0),
    do: :wxSizer.add(sizer, item, flag: @expand, proportion: proportion)

  defp gap(sizer, width), do: :wxSizer.addSpacer(sizer, width)

  def render(view, state) do
    feedback(view, state)
    :wxButton.setLabel(view.mode, mode_name(state.mode) <> "  ⇄")

    for {{caption, value, recall}, receipt} <- Enum.zip(view.receipts, state.receipts) do
      name = number(receipt.id) <> "  " <> mode_name(receipt.mode)
      :wxStaticText.setLabel(caption, name)
      :wxStaticText.setLabel(value, Math.format(receipt.value))
      :wxWindow.setToolTip(recall, "Recall " <> receipt.source)
      :wxWindow.setToolTip(value, receipt.source <> " = " <> Float.to_string(receipt.value))
      :wxWindow.show(recall)
    end
  end

  def feedback(view, state) do
    {text, result, color} =
      case state.status do
        :ready -> {"Enter an expression", "0", @accent}
        :editing -> {"Expression", "", @accent}
        {:result, id} -> {"Receipt " <> number(id), Math.format(state.answer), @accent}
        {:error, reason} -> {reason, "", @warning}
      end

    :wxWindow.setForegroundColour(view.message, color)
    :wxStaticText.setLabel(view.message, text)
    :wxWindow.setToolTip(view.message, text)
    :wxStaticText.setLabel(view.result, result)

    :wxFrame.setTitle(
      view.frame,
      "Ledger · Elixir · #{mode_name(state.mode)} · #{text} #{result}"
    )
  end

  defp mode_name(:deg), do: "DEG"
  defp mode_name(:rad), do: "RAD"
  defp number(id), do: "#" <> String.pad_leading(Integer.to_string(id), 2, "0")
end
