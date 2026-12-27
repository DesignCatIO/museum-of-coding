<?php

declare(strict_types=1);

namespace Summa;

use FFI;
use FFI\CData;

require_once __DIR__ . '/Sheet.php';
require_once __DIR__ . '/Gtk.php';

final class Summa
{
    private readonly FFI $g;
    private readonly Sheet $sheet;
    private CData $window;
    private CData $entry;
    private CData $result;
    private CData $message;
    private CData $copy;
    private CData $erase;
    private CData $empty;
    private CData $scroll;
    private array $modes = [];
    private array $rows = [];
    private bool $syncing = false;

    public function __construct(private readonly Gtk $ui)
    {
        $this->g = $ui->api;
        $this->sheet = new Sheet();
    }

    public function run(): void
    {
        $this->ui->start();
        $g = $this->g;
        $this->window = $this->ui->style($g->gtk_window_new(0), 'summa');
        $g->gtk_window_set_default_size($this->window, 896, 518);
        $g->gtk_window_set_title($this->window, 'Summa');
        $g->gtk_window_set_titlebar($this->window, $this->header());
        $this->ui->connect($this->window, 'destroy', fn() => $g->gtk_main_quit());
        $this->ui->connect($this->window, 'key-press-event', $this->shortcut(...));

        $body = $this->ui->box(0, 0, 'body');
        $g->gtk_container_add($this->window, $body);
        $this->ui->pack($body, $this->calculator(), true);
        $this->ui->pack($body, $this->paper());
        $g->gtk_widget_show_all($this->window);
        $this->updateReceipts();
        $this->refresh();
        $g->gtk_main();
    }

    private function header(): CData
    {
        $bar = $this->g->gtk_header_bar_new();
        $this->g->gtk_header_bar_set_title($bar, 'Summa');
        $this->g->gtk_header_bar_set_has_subtitle($bar, 0);
        $this->g->gtk_header_bar_set_show_close_button($bar, 1);
        $angles = $this->ui->box(0, 0, 'angles');
        foreach (Angle::cases() as $mode) {
            $button = $this->ui->button($mode->name, 'command', function () use ($mode) {
                if ($this->sheet->mode !== $mode) {
                    $this->sheet->changeMode($mode);
                }
                $this->refresh();
            });
            $this->modes[$mode->name] = $button;
            $this->ui->style($button, $mode === Angle::DEG ? 'degrees' : 'radians');
            $this->ui->pack($angles, $button);
        }
        $this->g->gtk_header_bar_pack_start($bar, $angles);
        $this->copy = $this->ui->button('Copy result', 'command', $this->copyResult(...));
        $this->g->gtk_widget_set_tooltip_text($this->copy, 'Copy displayed result  ·  Ctrl+Shift+C');
        $this->g->gtk_header_bar_pack_end($bar, $this->copy);
        return $bar;
    }

    private function calculator(): CData
    {
        $ui = $this->ui;
        $g = $this->g;
        $panel = $ui->box(1, 12, 'workbench');
        $display = $ui->box(1, 6, 'display');
        $this->entry = $g->gtk_entry_new();
        $g->gtk_entry_set_alignment($this->entry, 1);
        $g->gtk_entry_set_placeholder_text($this->entry, 'Enter an expression');
        $ui->connect($this->entry, 'activate', $this->evaluate(...));
        $ui->connect($this->entry, 'changed', function () {
            if (!$this->syncing) {
                $this->sheet->edit($this->g->gtk_entry_get_text($this->entry));
                $this->refresh(false);
            }
        });
        $this->result = $ui->label('0', 'result', 1);
        $ui->pack($display, $this->entry);
        $ui->pack($display, $this->result);
        $ui->pack($panel, $display);

        $commands = $ui->box(0, 7, 'commands');
        $this->message = $ui->label('', 'message');
        $ui->pack($commands, $this->message, true);
        $ui->pack($commands, $ui->button('Clear', 'clear', $this->clear(...)));
        $ui->pack($commands, $ui->button('⌫', 'backspace', $this->backspace(...)));
        $ui->pack($panel, $commands);
        $ui->pack($panel, $this->keypad(), true);
        return $panel;
    }

    private function keypad(): CData
    {
        $grid = $this->ui->style($this->g->gtk_grid_new(), 'keys');
        $this->g->gtk_grid_set_column_homogeneous($grid, 1);
        $this->g->gtk_grid_set_row_homogeneous($grid, 1);
        $this->g->gtk_grid_set_column_spacing($grid, 8);
        $this->g->gtk_grid_set_row_spacing($grid, 8);
        $layout = [
            ['sin', 'cos', 'tan', '(', ')', 'xʸ', '÷'],
            ['asin', 'acos', 'atan', '7', '8', '9', '×'],
            ['ln', 'log₁₀', 'exp', '4', '5', '6', '−'],
            ['x²', '√x', '1/x', '1', '2', '3', '+'],
            ['π', 'e', 'x!', '0', '.', 'Ans', '='],
        ];
        foreach ($layout as $row => $keys) {
            foreach ($keys as $col => $key) {
                $text = match ($key) {
                    'sin', 'cos', 'tan', 'asin', 'acos', 'atan', 'ln', 'exp' => "$key(",
                    'log₁₀' => 'log10(', '√x' => 'sqrt(', '1/x' => 'inv(',
                    'xʸ' => '^', 'x²' => '^2', 'x!' => '!',
                    default => $key,
                };
                $class = match (true) {
                    $key === '=' => 'evaluate',
                    $col < 3 => 'science',
                    $col === 6 || $row === 0 => 'operator',
                    default => 'digit',
                };
                $action = $key === '=' ? $this->evaluate(...) : fn() => $this->insert($text);
                $button = $this->ui->button($key, $class, $action);
                if ($col < 3 || $key === 'Ans') {
                    $hint = match ($key) {
                        'π' => 'pi', 'e' => 'Euler’s number',
                        'x²' => 'Square  ·  ^2', 'x!' => 'Factorial  ·  !',
                        'Ans' => 'Last successful answer',
                        default => $text . 'x)',
                    };
                    $this->g->gtk_widget_set_tooltip_text($button, $hint);
                }
                $this->g->gtk_widget_set_hexpand($button, 1);
                $this->g->gtk_widget_set_vexpand($button, 1);
                $this->g->gtk_grid_attach($grid, $button, $col, $row, 1, 1);
            }
        }
        return $grid;
    }

    private function paper(): CData
    {
        $ui = $this->ui;
        $g = $this->g;
        $paper = $ui->box(1, 0, 'paper');
        $g->gtk_widget_set_size_request($paper, 288, -1);
        $head = $ui->box(0, 12, 'paperhead');
        $ui->pack($head, $ui->label('Receipts', 'heading'), true);
        $this->erase = $ui->button('Clear list', 'erase', function () {
            $this->sheet->clearReceipts();
            $this->updateReceipts();
            $this->refresh();
        });
        $ui->pack($head, $this->erase);
        $ui->pack($paper, $head);
        $this->empty = $ui->label("Your results will appear here.\nSelect a receipt to edit it.", 'empty', .5);
        $ui->pack($paper, $this->empty, true);
        $this->scroll = $g->gtk_scrolled_window_new(null, null);
        $g->gtk_scrolled_window_set_policy($this->scroll, 2, 1);
        $list = $ui->box(1, 0, 'receipts');
        $g->gtk_container_add($this->scroll, $list);
        $ui->pack($paper, $this->scroll, true);

        // Reuse a fixed number of native buttons and FFI callback trampolines.
        for ($index = 0; $index < Sheet::CAPACITY; ++$index) {
            $button = $ui->button('', 'receipt', function () use ($index) {
                $this->sheet->recall($index);
                $this->refresh();
                $this->g->gtk_editable_set_position($this->entry, -1);
                $this->g->gtk_label_set_text($this->message, 'Recalled  ·  Edit or press Enter');
            });
            $ui->style($button, 'latest', $index === 0);
            $box = $ui->box(1, 5, 'slip');
            $line = $ui->box(0, 8, 'line');
            $mode = $ui->label('', 'mode');
            $source = $ui->label('', 'source', 1);
            $total = $ui->label('', 'total', 1);
            $g->gtk_label_set_ellipsize($source, 2);
            $g->gtk_label_set_single_line_mode($source, 1);
            $ui->pack($line, $mode);
            $ui->pack($line, $source, true);
            $ui->pack($box, $line);
            $ui->pack($box, $total);
            $g->gtk_container_add($button, $box);
            $ui->pack($list, $button);
            $this->rows[] = [$button, $mode, $source, $total];
        }
        return $paper;
    }

    private function updateReceipts(): void
    {
        $items = $this->sheet->receipts;
        $g = $this->g;
        $g->gtk_widget_set_sensitive($this->erase, (int) ($items !== []));
        $g->gtk_widget_set_visible($this->scroll, (int) ($items !== []));
        $g->gtk_widget_set_visible($this->empty, (int) ($items === []));
        foreach ($this->rows as $index => [$button, $mode, $source, $total]) {
            $g->gtk_widget_set_visible($button, (int) isset($items[$index]));
            if (isset($items[$index])) {
                $receipt = $items[$index];
                $g->gtk_label_set_text($mode, $receipt->mode->name);
                $g->gtk_label_set_text($source, $receipt->source);
                $g->gtk_label_set_text($total, $receipt->total());
                $g->gtk_widget_set_tooltip_text($button, 'Recall  ·  ' . $receipt->source);
            }
        }
        $g->gtk_adjustment_set_value($g->gtk_scrolled_window_get_vadjustment($this->scroll), 0);
    }

    private function refresh(bool $focus = true): void
    {
        $s = $this->sheet;
        $g = $this->g;
        if ($s->source !== $g->gtk_entry_get_text($this->entry)) {
            $this->syncing = true;
            try {
                $g->gtk_entry_set_text($this->entry, $s->source);
                $g->gtk_editable_set_position($this->entry, -1);
            } finally {
                $this->syncing = false;
            }
        }
        if ($focus) {
            $g->gtk_entry_grab_focus_without_selecting($this->entry);
        }
        foreach ($this->modes as $name => $button) {
            $this->ui->style($button, 'current', $s->mode->name === $name);
        }
        $this->ui->style($this->entry, 'error', $s->error !== null);
        $this->ui->style($this->message, 'error', $s->error !== null);
        $g->gtk_widget_set_sensitive($this->copy, (int) ($s->committed !== null));
        $g->gtk_label_set_text($this->result, $s->committed?->total() ?? ($s->source === '' ? '0' : '—'));
        $g->gtk_label_set_text($this->message, $s->error ?? match (true) {
            $s->committed !== null => 'Saved to receipts',
            $s->source === '' => 'Ready',
            default => 'Press Enter to calculate',
        });
    }

    private function evaluate(): void
    {
        $this->sheet->submit();
        $this->refresh();
        if ($this->sheet->committed !== null) {
            $this->g->gtk_editable_set_position($this->entry, -1);
            $this->updateReceipts();
        }
    }

    private function clear(): void
    {
        $this->sheet->edit('');
        $this->refresh();
    }

    private function insert(string $text): void
    {
        $g = $this->g;
        $g->gtk_entry_grab_focus_without_selecting($this->entry);
        $g->gtk_editable_delete_selection($this->entry);
        $position = $this->g->new('int');
        $position->cdata = $g->gtk_editable_get_position($this->entry);
        $committed = $this->sheet->committed !== null;
        $g->gtk_editable_insert_text($this->entry, $text, -1, FFI::addr($position));
        $g->gtk_editable_set_position($this->entry, $committed ? -1 : $position->cdata);
    }

    private function backspace(): void
    {
        $g = $this->g;
        $g->gtk_entry_grab_focus_without_selecting($this->entry);
        $pos = $g->gtk_editable_get_position($this->entry);
        if ($g->gtk_editable_get_selection_bounds($this->entry, null, null)) {
            $g->gtk_editable_delete_selection($this->entry);
        } elseif ($pos > 0) {
            $g->gtk_editable_delete_text($this->entry, $pos - 1, $pos);
        }
    }

    private function copyResult(): void
    {
        if ($this->sheet->committed !== null) {
            $clipboard = $this->g->gtk_clipboard_get($this->g->gdk_atom_intern('CLIPBOARD', 0));
            $this->g->gtk_clipboard_set_text($clipboard, $this->sheet->committed->total(), -1);
            $this->g->gtk_label_set_text($this->message, 'Result copied');
            $this->g->gtk_entry_grab_focus_without_selecting($this->entry);
        }
    }

    private function shortcut(CData $event): bool
    {
        $key = $this->g->new('unsigned int');
        $state = $this->g->new('unsigned int');
        $this->g->gdk_event_get_keyval($event, FFI::addr($key));
        $this->g->gdk_event_get_state($event, FFI::addr($state));
        $mods = $state->cdata & 13; // Shift, Control and Alt
        if ($mods === 4 && $key->cdata === ord('q')) {
            $this->g->gtk_widget_destroy($this->window);
        } elseif ($mods === 5 && $key->cdata === ord('C')) {
            $this->copyResult();
        } elseif ($mods === 0 && $key->cdata === 0xff1b) {
            $this->clear();
        } elseif ($mods <= 1 && $key->cdata === ord('=')) {
            $this->evaluate();
        } elseif ($mods <= 1 && $this->sheet->committed !== null
            && $this->g->gtk_widget_has_focus($this->entry)
            && !$this->g->gtk_editable_get_selection_bounds($this->entry, null, null)
            && $this->g->gtk_editable_get_position($this->entry) === $this->g->gtk_entry_get_text_length($this->entry)
        ) {
            // Appending an operator replaces the entry with Ans and the operator.
            // Set the caret explicitly, since GTK would advance from the old length.
            $code = $this->g->gdk_keyval_to_unicode($key->cdata);
            if ($code > 127 || !str_contains('+-*/^!', chr($code))) {
                return false;
            }
            $this->insert(chr($code));
        } else {
            return false; // GTK handles editing, focus and Entry::activate.
        }
        return true;
    }
}

(new Summa(new Gtk()))->run();
