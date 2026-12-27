<?php

declare(strict_types=1);

namespace Summa;

use Closure;
use FFI;
use FFI\CData;
use RuntimeException;
use Throwable;

final class Gtk
{
    public readonly FFI $api;

    /** Keep both the PHP callable and its C callback alive through gtk_main. */
    private array $callbacks = [];

    public function __construct()
    {
        $this->api = FFI::cdef(file_get_contents(__DIR__ . '/gtk.h'), 'libgtk-3.so.0');
    }

    public function start(): void
    {
        $g = $this->api;
        if (!$g->gtk_init_check(null, null)) {
            throw new RuntimeException('GTK could not open the display.');
        }
        $css = $g->gtk_css_provider_new();
        if (!$g->gtk_css_provider_load_from_data($css, file_get_contents(__DIR__ . '/summa.css'), -1, null)) {
            throw new RuntimeException('GTK could not load summa.css.');
        }
        $g->gtk_style_context_add_provider_for_screen($g->gdk_screen_get_default(), $css, 600);
    }

    public function connect(CData $widget, string $signal, Closure $action): void
    {
        $handler = $this->api->new('Handler');
        if ($signal === 'key-press-event') {
            $handler->event = $callback = static function ($widget, $event, $data) use ($action): int {
                try {
                    return (int) $action($event);
                } catch (Throwable $e) {
                    error_log((string) $e);
                    return 1;
                }
            };
        } else {
            $handler->simple = $callback = static function ($widget, $data) use ($action): void {
                try {
                    $action();
                } catch (Throwable $e) {
                    error_log((string) $e);
                }
            };
        }
        $this->callbacks[] = [$handler, $callback];
        $this->api->g_signal_connect_data($widget, $signal, $handler->generic, null, null, 0);
    }

    public function style(CData $widget, string $class, bool $enabled = true): CData
    {
        $context = $this->api->gtk_widget_get_style_context($widget);
        if ($enabled) {
            $this->api->gtk_style_context_add_class($context, $class);
        } else {
            $this->api->gtk_style_context_remove_class($context, $class);
        }
        return $widget;
    }

    public function box(int $orientation, int $gap, string $class): CData
    {
        return $this->style($this->api->gtk_box_new($orientation, $gap), $class);
    }

    public function pack(CData $box, CData $child, bool $expand = false): void
    {
        $this->api->gtk_box_pack_start($box, $child, (int) $expand, 1, 0);
    }

    public function label(string $text, string $class, float $alignment = 0): CData
    {
        $label = $this->style($this->api->gtk_label_new($text), $class);
        $this->api->gtk_label_set_xalign($label, $alignment);
        return $label;
    }

    public function button(string $text, string $class, Closure $action): CData
    {
        $button = $text === '' ? $this->api->gtk_button_new() : $this->api->gtk_button_new_with_label($text);
        $this->api->gtk_widget_set_focus_on_click($button, 0);
        $this->connect($button, 'clicked', $action);
        return $this->style($button, $class);
    }
}
