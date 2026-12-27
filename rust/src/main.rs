use eframe::egui;
struct Calc;
impl eframe::App for Calc {
    fn update(&mut self, ctx: &egui::Context, _: &mut eframe::Frame) {
        egui::CentralPanel::default().show(ctx, |ui| {
            ui.label("Live preview");
        });
    }
}
fn main() -> eframe::Result {
    eframe::run_native(
        "Radian",
        Default::default(),
        Box::new(|_| Ok(Box::new(Calc))),
    )
}
