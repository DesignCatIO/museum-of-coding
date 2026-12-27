use super::{ALERT, AMBER, INK, LINE, MINT, SCREEN};
use eframe::egui::{self, Button, Color32, Event, Key, Rect, RichText, Ui, vec2};

#[derive(Clone, Copy)]
enum Action {
    Insert(&'static str),
    Press(Key),
}

impl Action {
    fn event(self) -> Event {
        match self {
            Self::Insert(text) => Event::Text(text.into()),
            Self::Press(key) => Event::Key {
                key,
                physical_key: None,
                pressed: true,
                repeat: false,
                modifiers: Default::default(),
            },
        }
    }
}

use Action::{Insert, Press};
type Cap = (&'static str, Action, &'static str);

const SCIENCE: [[Cap; 3]; 6] = [
    [
        ("sin", Insert("sin("), "Sine"),
        ("cos", Insert("cos("), "Cosine"),
        ("tan", Insert("tan("), "Tangent"),
    ],
    [
        ("asin", Insert("asin("), "Inverse sine"),
        ("acos", Insert("acos("), "Inverse cosine"),
        ("atan", Insert("atan("), "Inverse tangent"),
    ],
    [
        ("ln", Insert("ln("), "Natural logarithm"),
        ("log", Insert("log10("), "Base-10 logarithm"),
        ("exp", Insert("exp("), "Exponential · e to a power"),
    ],
    [
        ("x²", Insert("^2"), "Square · append ^2"),
        ("√x", Insert("sqrt("), "Square root"),
        ("1/x", Insert("inv("), "Reciprocal"),
    ],
    [
        ("π", Insert("pi"), "Pi"),
        ("e", Insert("e"), "Euler’s number"),
        ("x!", Insert("!"), "Factorial · integers 0 through 170"),
    ],
    [
        ("Ans", Insert("Ans"), "Last saved answer"),
        ("x^y", Insert("^"), "Raise to a power"),
        ("EE", Insert("E"), "Decimal exponent · 1E-3"),
    ],
];

const BASIC: [&[Cap]; 6] = [
    &[
        ("(", Insert("("), "Open group"),
        (")", Insert(")"), "Close group"),
        (
            "DEL",
            Press(Key::Backspace),
            "Delete selection or previous character",
        ),
        ("C", Press(Key::Escape), "Clear expression · Esc"),
    ],
    &[
        ("7", Insert("7"), "7"),
        ("8", Insert("8"), "8"),
        ("9", Insert("9"), "9"),
        ("÷", Insert("÷"), "Divide · /"),
    ],
    &[
        ("4", Insert("4"), "4"),
        ("5", Insert("5"), "5"),
        ("6", Insert("6"), "6"),
        ("×", Insert("×"), "Multiply · *"),
    ],
    &[
        ("1", Insert("1"), "1"),
        ("2", Insert("2"), "2"),
        ("3", Insert("3"), "3"),
        ("−", Insert("−"), "Subtract or negate · -"),
    ],
    &[
        ("0", Insert("0"), "0"),
        (".", Insert("."), "Decimal point"),
        ("+", Insert("+"), "Add"),
    ],
    &[("=", Press(Key::Enter), "Save answer · Enter")],
];

pub(super) fn show(ui: &mut Ui) -> Option<Event> {
    let area = ui.available_rect_before_wrap();
    let gap = 7.;
    let width = (area.width() - 7. * gap) / 7.;
    let height = (area.height() - 5. * gap) / 6.;
    let mut event = None;
    for row in 0..6 {
        let mut x = area.left();
        let y = area.top() + row as f32 * (height + gap);
        for (col, &(label, action, hint)) in SCIENCE[row].iter().chain(BASIC[row]).enumerate() {
            if col == 3 {
                x += gap;
            }
            let span = match label {
                "0" => 2.,
                "=" => 4.,
                _ => 1.,
            };
            let w = span * (width + gap) - gap;
            let rect = Rect::from_min_size(egui::pos2(x, y), vec2(w, height));
            x += w + gap;
            let (bg, fg, size) = match label {
                "=" => (AMBER, SCREEN, 26.),
                "C" | "DEL" => (Color32::from_rgb(68, 49, 55), ALERT, 16.),
                "+" | "−" | "×" | "÷" => (Color32::from_rgb(74, 57, 44), AMBER, 24.),
                "Ans" => (Color32::from_rgb(74, 57, 44), AMBER, 17.),
                _ if col < 3 => (Color32::from_rgb(36, 52, 61), MINT, 17.),
                _ => (LINE, INK, 21.),
            };
            let label = RichText::new(label).monospace().color(fg).size(size);
            let response = ui.place(rect, Button::new(label).fill(bg).corner_radius(5));
            #[cfg(test)]
            assert!(
                response.rect.width() <= rect.width() + 1.
                    && response.rect.height() <= rect.height() + 1.
            );
            if response.clicked() {
                event = Some(action.event());
            }
            if response.hovered() || response.has_focus() {
                ui.painter()
                    .rect_stroke(rect, 5., (1., INK), egui::StrokeKind::Inside);
            }
            if hint.len() > 1 {
                response.on_hover_text(hint);
            }
        }
    }
    event
}
