mod keypad;

use calc_gui::{Angle, LIMIT, display, session::Session};
use eframe::egui::{
    self, Align, Align2, Button, Color32, Context, Event, FontId, Frame, Id, Key, Layout, Margin,
    RichText, Stroke, TextEdit, Ui,
    text::{CCursor, CCursorRange},
    vec2,
};

const CANVAS: Color32 = Color32::from_rgb(28, 33, 42);
const PANEL: Color32 = Color32::from_rgb(23, 28, 36);
const SCREEN: Color32 = Color32::from_rgb(15, 20, 27);
const LINE: Color32 = Color32::from_rgb(56, 66, 80);
const INK: Color32 = Color32::from_rgb(236, 239, 245);
const SUB: Color32 = Color32::from_rgb(163, 179, 197);
const AMBER: Color32 = Color32::from_rgb(255, 176, 100);
const MINT: Color32 = Color32::from_rgb(109, 227, 196);
const ALERT: Color32 = Color32::from_rgb(255, 142, 130);

#[derive(Default)]
struct Calc {
    session: Session,
    pending: Option<Event>,
    history_hidden: bool,
}

fn editor() -> Id {
    Id::new("expression")
}

fn move_caret(ctx: &Context, pos: usize) {
    let mut state = TextEdit::load_state(ctx, editor()).unwrap_or_default();
    state
        .cursor
        .set_char_range(Some(CCursorRange::one(CCursor::new(pos))));
    state.store(ctx, editor());
}

fn angle_name(mode: Angle) -> &'static str {
    match mode {
        Angle::Degrees => "DEG",
        Angle::Radians => "RAD",
    }
}

impl Calc {
    fn toolbar(&mut self, ctx: &Context) {
        egui::TopBottomPanel::top("mode")
            .frame(
                Frame::new()
                    .fill(PANEL)
                    .inner_margin(Margin::symmetric(18, 11)),
            )
            .show(ctx, |ui| {
                ui.horizontal(|ui| {
                    ui.set_height(32.);
                    let (rect, _) = ui.allocate_exact_size(vec2(34., 30.), egui::Sense::hover());
                    let wave = (0..=32)
                        .map(|i| {
                            let t = i as f32 / 32.;
                            rect.left_center()
                                + vec2(t * 32., -10. * (t * std::f32::consts::TAU).sin())
                        })
                        .collect();
                    ui.painter()
                        .add(egui::Shape::line(wave, Stroke::new(2.5_f32, AMBER)));
                    ui.label(RichText::new("Radian").size(23.).strong().color(INK));
                    ui.add_space(20.);
                    ui.label(RichText::new("Angle").color(SUB));
                    for angle in [Angle::Degrees, Angle::Radians] {
                        let active = self.session.angle == angle;
                        let label = RichText::new(angle_name(angle))
                            .monospace()
                            .size(15.)
                            .color(if active { SCREEN } else { INK });
                        let response = ui
                            .add_sized(
                                [58., 29.],
                                Button::new(label).fill(if active { AMBER } else { LINE }),
                            )
                            .on_hover_text(format!("Trigonometry in {angle:?}"));
                        if response.clicked() {
                            if !active {
                                self.session.angle = angle;
                                self.session.committed = false;
                            }
                            ui.memory_mut(|m| m.request_focus(editor()));
                        }
                    }
                    ui.with_layout(Layout::right_to_left(Align::Center), |ui| {
                        let label = if self.history_hidden {
                            "Show history"
                        } else {
                            "Hide history"
                        };
                        if ui
                            .add_sized(
                                [116., 29.],
                                Button::new(RichText::new(label).color(INK)).fill(LINE),
                            )
                            .clicked()
                        {
                            self.history_hidden = !self.history_hidden;
                            ui.memory_mut(|m| m.request_focus(editor()));
                        }
                    });
                });
            });
    }

    fn history(&mut self, ctx: &Context) {
        if self.history_hidden {
            return;
        }
        let mut recall = None;
        egui::SidePanel::right("history")
            .exact_width(230.)
            .resizable(false)
            .frame(Frame::new().fill(PANEL).inner_margin(14))
            .show(ctx, |ui| {
                ui.horizontal(|ui| {
                    ui.label(RichText::new("History").strong().size(18.).color(INK));
                    ui.with_layout(Layout::right_to_left(Align::Center), |ui| {
                        ui.label(
                            RichText::new(format!("{} / 50", self.session.history.len()))
                                .monospace()
                                .color(SUB),
                        );
                    });
                });
                ui.add_space(6.);
                ui.separator();
                if self.session.history.is_empty() {
                    ui.add_space(15.);
                    ui.label(RichText::new("Press Enter to save the first result.").color(SUB));
                }
                egui::ScrollArea::vertical()
                    .id_salt("records")
                    .show(ui, |ui| {
                        for (i, record) in self.session.history.iter().enumerate() {
                            let (rect, response) = ui.allocate_exact_size(
                                vec2(ui.available_width(), 59.),
                                egui::Sense::click(),
                            );
                            let painter = ui.painter();
                            if response.hovered() || response.has_focus() {
                                painter.rect_filled(rect, 4., LINE);
                            }
                            let mut expr = record.expression.chars().take(19).collect::<String>();
                            if expr.len() < record.expression.len() {
                                expr.push('…');
                            }
                            painter.text(
                                rect.left_top() + vec2(6., 8.),
                                Align2::LEFT_TOP,
                                expr,
                                FontId::monospace(14.),
                                INK,
                            );
                            painter.text(
                                rect.left_bottom() + vec2(6., -7.),
                                Align2::LEFT_BOTTOM,
                                angle_name(record.angle),
                                FontId::monospace(12.),
                                SUB,
                            );
                            painter.text(
                                rect.right_bottom() - vec2(10., 7.),
                                Align2::RIGHT_BOTTOM,
                                display(record.value),
                                FontId::monospace(13.),
                                AMBER,
                            );
                            if response
                                .on_hover_text(format!(
                                    "Recall in {}\n{}",
                                    angle_name(record.angle),
                                    record.expression
                                ))
                                .clicked()
                            {
                                recall = Some(i);
                            }
                            ui.separator();
                        }
                    });
            });
        if let Some(index) = recall {
            self.session.recall(index);
            move_caret(ctx, self.session.expression.chars().count());
            ctx.memory_mut(|m| m.request_focus(editor()));
            ctx.request_repaint();
        }
    }

    fn keyboard(&mut self, ctx: &Context) -> bool {
        let mut commit = false;
        let mut end = false;
        let mut focus = false;
        // Drain command keys once, independent of the editor's focus transition.
        // All normal text and editing commands stay in egui's native event stream.
        ctx.input_mut(|input| {
            if let Some(event) = self.pending.take() {
                input.events.insert(0, event);
            }
            input.events.retain(|event| {
                match event {
                    Event::Key {
                        key: Key::Enter,
                        pressed: true,
                        repeat,
                        ..
                    } => {
                        commit |= !repeat;
                        focus = true;
                        return false;
                    }
                    Event::Key {
                        key: Key::Escape,
                        pressed: true,
                        ..
                    } => {
                        self.session.clear();
                        focus = true;
                        end = true;
                        return false;
                    }
                    Event::Text(s) | Event::Paste(s) => {
                        end |= self.session.begin_input(s);
                        focus = true;
                    }
                    Event::Key {
                        key:
                            Key::ArrowLeft
                            | Key::ArrowRight
                            | Key::Home
                            | Key::End
                            | Key::Backspace
                            | Key::Delete,
                        pressed: true,
                        ..
                    } => {
                        self.session.committed = false;
                        focus = true;
                    }
                    _ => {}
                }
                true
            });
        });
        if end {
            move_caret(ctx, self.session.expression.chars().count());
        }
        if focus || ctx.memory(|m| m.focused().is_none()) {
            ctx.memory_mut(|m| m.request_focus(editor()));
        }
        commit
    }

    fn readout(&mut self, ui: &mut Ui) {
        let ctx = ui.ctx().clone();
        let commit = self.keyboard(&ctx);
        let out = TextEdit::singleline(&mut self.session.expression)
            .id(editor())
            .return_key(None)
            .font(FontId::monospace(21.))
            .desired_width(f32::INFINITY)
            .margin(Margin::symmetric(11, 9))
            .text_color(INK)
            .hint_text("Type an expression")
            // Keep a sentinel character so an overlong paste can't evaluate a valid prefix.
            .char_limit(LIMIT + 1)
            .show(ui);
        if out.response.changed() || out.response.clicked() {
            self.session.committed = false;
        }
        if commit {
            let _ = self.session.commit();
            ctx.request_repaint();
        }

        ui.add_space(5.);
        let (rect, _) =
            ui.allocate_exact_size(vec2(ui.available_width(), 55.), egui::Sense::hover());
        let (status, tint, text, size) = if self.session.expression.is_empty() {
            ("READY", SUB, String::from("0"), 38.)
        } else {
            match self.session.preview() {
                Ok(n) if self.session.committed => ("SAVED", AMBER, display(n), 38.),
                Ok(n) => ("LIVE", MINT, display(n), 38.),
                Err(err) => {
                    let (span, message) = err.detail();
                    let x = |index| {
                        out.galley_pos.x + out.galley.pos_from_cursor(CCursor::new(index)).left()
                    };
                    let left = x(span.start);
                    let right = x(span.end).max(left + 8.);
                    let y = out.response.rect.bottom() - 6.;
                    ui.painter().with_clip_rect(out.response.rect).hline(
                        left..=right,
                        y,
                        Stroke::new(1.5_f32, ALERT),
                    );
                    ("CHECK", ALERT, message.to_owned(), 18.)
                }
            }
        };
        let painter = ui.painter();
        painter.circle_filled(rect.left_center() + vec2(5., 0.), 3.5, tint);
        painter.text(
            rect.left_center() + vec2(17., 0.),
            Align2::LEFT_CENTER,
            status,
            FontId::monospace(14.),
            tint,
        );
        let size = f32::min(
            size,
            (rect.width() - 90.) / (text.chars().count() as f32 * 0.62),
        );
        painter.text(
            rect.right_center(),
            Align2::RIGHT_CENTER,
            text,
            FontId::monospace(size),
            tint,
        );
        ui.separator();
        ui.horizontal(|ui| {
            ui.label(RichText::new("Ans").monospace().color(AMBER));
            ui.label(
                RichText::new(
                    self.session
                        .ans()
                        .map(display)
                        .unwrap_or_else(|| "—".into()),
                )
                .monospace()
                .color(INK),
            );
            ui.with_layout(Layout::right_to_left(Align::Center), |ui| {
                ui.label(
                    RichText::new("Enter to save   ·   Esc to clear")
                        .size(13.)
                        .color(SUB),
                );
            });
        });
    }

    fn show(&mut self, ctx: &Context) {
        if ctx.input(|i| i.modifiers.command && i.key_pressed(Key::Q)) {
            ctx.send_viewport_cmd(egui::ViewportCommand::Close);
        }
        self.toolbar(ctx);
        self.history(ctx);
        egui::CentralPanel::default()
            .frame(Frame::new().fill(CANVAS).inner_margin(16))
            .show(ctx, |ui| {
                Frame::new()
                    .fill(SCREEN)
                    .corner_radius(7)
                    .inner_margin(13)
                    .show(ui, |ui| self.readout(ui));
                ui.add_space(10.);
                if let Some(event) = keypad::show(ui) {
                    self.pending = Some(event);
                    ctx.request_repaint();
                }
            });
    }
}

impl eframe::App for Calc {
    fn update(&mut self, ctx: &Context, _: &mut eframe::Frame) {
        self.show(ctx);
    }
}

fn main() -> eframe::Result {
    let options = eframe::NativeOptions {
        viewport: egui::ViewportBuilder::default()
            .with_inner_size([860., 586.])
            .with_min_inner_size([732., 500.]),
        ..Default::default()
    };
    eframe::run_native(
        "Radian",
        options,
        Box::new(|cc| {
            let mut theme = egui::Visuals::dark();
            theme.selection.stroke = Stroke::new(1.25_f32, MINT);
            theme.selection.bg_fill = Color32::from_rgb(35, 86, 88);
            theme.extreme_bg_color = SCREEN;
            theme.widgets.noninteractive.bg_stroke = Stroke::new(1_f32, LINE);
            cc.egui_ctx.set_visuals(theme);
            Ok(Box::<Calc>::default())
        }),
    )
}

#[cfg(test)]
mod tests {
    use super::*;
    use egui::{Rect, pos2};

    fn frame(ctx: &Context, app: &mut Calc, events: Vec<Event>) {
        let input = egui::RawInput {
            screen_rect: Some(Rect::from_min_size(pos2(0., 0.), vec2(732., 500.))),
            events,
            ..Default::default()
        };
        let _ = ctx.run(input, |ctx| app.show(ctx));
    }

    fn click(ctx: &Context, app: &mut Calc, x: f32, y: f32) {
        let pos = pos2(x, y);
        for pressed in [true, false] {
            frame(
                ctx,
                app,
                vec![
                    Event::PointerMoved(pos),
                    Event::PointerButton {
                        pos,
                        button: egui::PointerButton::Primary,
                        pressed,
                        modifiers: Default::default(),
                    },
                ],
            );
        }
        frame(ctx, app, vec![]);
    }

    #[test]
    fn keypad_inserts_at_the_keyboard_caret() {
        let ctx = Context::default();
        let mut app = Calc::default();
        frame(&ctx, &mut app, vec![Event::Text("1+3".into())]);
        frame(
            &ctx,
            &mut app,
            vec![key(Key::ArrowLeft, true), key(Key::ArrowLeft, false)],
        );
        // The numeric keys occupy the right four columns.
        click(&ctx, &mut app, 321., 381.);
        assert_eq!(app.session.expression, "1+23");
        click(&ctx, &mut app, 368., 468.);
        assert_eq!(app.session.ans(), Some(24.));
    }

    #[test]
    fn pointer_correction_and_overlong_paste_preserve_the_saved_answer() {
        let ctx = Context::default();
        let mut app = Calc::default();
        frame(&ctx, &mut app, vec![Event::Text("6*7".into())]);
        click(&ctx, &mut app, 368., 468.); // =
        click(&ctx, &mut app, 112., 381.); // square root
        assert_eq!(app.session.expression, "sqrt(");
        frame(&ctx, &mut app, vec![Event::Text("9x".into())]);
        click(&ctx, &mut app, 368., 468.);
        assert_eq!(app.session.ans(), Some(42.));
        click(&ctx, &mut app, 387., 258.); // DEL
        click(&ctx, &mut app, 321., 258.); // )
        assert_eq!(app.session.preview(), Ok(3.));
        click(&ctx, &mut app, 368., 468.);
        click(&ctx, &mut app, 451., 258.); // C
        let oversized = format!("1{}+2", " ".repeat(LIMIT));
        frame(&ctx, &mut app, vec![Event::Paste(oversized)]);
        click(&ctx, &mut app, 368., 468.);
        assert!(app.session.preview().is_err());
        assert_eq!(app.session.ans(), Some(3.));
        assert_eq!(app.session.history.len(), 2);
    }

    #[test]
    fn history_collapses_and_restores_an_expression_in_its_original_mode() {
        let ctx = Context::default();
        let mut app = Calc::default();
        frame(
            &ctx,
            &mut app,
            vec![
                Event::Text("sin(30)".into()),
                key(Key::Enter, true),
                key(Key::Enter, false),
            ],
        );
        frame(&ctx, &mut app, vec![]);
        click(&ctx, &mut app, 650., 24.);
        assert!(app.history_hidden);
        click(&ctx, &mut app, 300., 24.);
        assert_eq!(app.session.angle, Angle::Radians);
        frame(
            &ctx,
            &mut app,
            vec![key(Key::Escape, true), key(Key::Escape, false)],
        );
        assert!(app.session.expression.is_empty());
        click(&ctx, &mut app, 650., 24.);
        assert!(!app.history_hidden);
        click(&ctx, &mut app, 600., 131.);
        assert_eq!(app.session.angle, Angle::Degrees);
        assert_eq!(app.session.expression, "sin(30)");
        assert_eq!(app.session.history.len(), 1);
    }

    fn key(key: Key, pressed: bool) -> Event {
        Event::Key {
            key,
            physical_key: None,
            pressed,
            repeat: false,
            modifiers: Default::default(),
        }
    }

    #[test]
    fn focus_changes_and_repaints_do_not_double_enter() {
        let ctx = Context::default();
        let mut app = Calc::default();
        frame(&ctx, &mut app, vec![Event::Text("6*7".into())]);
        for _ in 0..6 {
            frame(&ctx, &mut app, vec![]);
            assert_eq!(app.session.preview(), Ok(42.));
            assert!(app.session.history.is_empty());
        }
        ctx.memory_mut(|m| m.surrender_focus(editor()));
        frame(
            &ctx,
            &mut app,
            vec![key(Key::Enter, true), key(Key::Enter, false)],
        );
        for _ in 0..6 {
            frame(&ctx, &mut app, vec![]);
        }
        assert_eq!(app.session.history.len(), 1);
        frame(&ctx, &mut app, vec![Event::Text("sqrt(".into())]);
        assert_eq!(app.session.expression, "sqrt(");
        assert!(app.session.preview().is_err());
        assert_eq!(app.session.ans(), Some(42.));
        frame(
            &ctx,
            &mut app,
            vec![
                Event::Text("9)".into()),
                key(Key::Enter, true),
                key(Key::Enter, false),
            ],
        );
        assert_eq!(app.session.ans(), Some(3.));
        frame(&ctx, &mut app, vec![Event::Text("*4".into())]);
        assert_eq!(app.session.preview(), Ok(12.));
    }
}
