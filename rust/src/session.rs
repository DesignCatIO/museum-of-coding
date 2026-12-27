use crate::{Angle, Error, evaluate};
use std::collections::VecDeque;

#[derive(Clone)]
pub struct Record {
    pub expression: String,
    pub angle: Angle,
    pub value: f64,
}

#[derive(Default)]
pub struct Session {
    pub expression: String,
    pub angle: Angle,
    pub history: VecDeque<Record>,
    pub committed: bool,
}

impl Session {
    pub fn ans(&self) -> Option<f64> {
        self.history.front().map(|r| r.value)
    }

    pub fn preview(&self) -> Result<f64, Error> {
        // A committed expression may itself contain Ans. Never feed it its own result.
        if self.committed
            && let Some(value) = self.ans()
        {
            return Ok(value);
        }
        evaluate(&self.expression, self.angle, self.ans())
    }

    pub fn commit(&mut self) -> Result<(), Error> {
        if !self.committed {
            self.history.push_front(Record {
                expression: self.expression.clone(),
                angle: self.angle,
                value: self.preview()?,
            });
            self.history.truncate(50);
            self.committed = true;
        }
        Ok(())
    }

    pub fn clear(&mut self) {
        self.expression.clear();
        self.committed = false;
    }

    /// Prepare the editor for an insertion. True means move its caret to the end.
    pub fn begin_input(&mut self, text: &str) -> bool {
        if !self.committed {
            return false;
        }
        self.clear();
        if text.starts_with(['+', '-', '−', '*', '×', '/', '÷', '^', '!']) {
            self.expression.push_str("Ans");
        }
        true
    }

    pub fn recall(&mut self, index: usize) {
        let record = &self.history[index];
        self.expression.clone_from(&record.expression);
        self.angle = record.angle;
        self.committed = false;
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn enter(s: &mut Session, text: &str) {
        s.begin_input(text);
        s.expression.push_str(text);
    }

    #[test]
    fn preview_is_pure_and_enter_is_idempotent() {
        let mut s = Session::default();
        enter(&mut s, "6*7");
        for _ in 0..8 {
            assert_eq!(s.preview(), Ok(42.));
            assert_eq!(s.ans(), None);
            assert!(s.history.is_empty());
        }
        s.commit().unwrap();
        s.commit().unwrap();
        assert_eq!(s.history.len(), 1);
        enter(&mut s, "+2");
        assert_eq!(s.expression, "Ans+2");
        s.commit().unwrap();
        assert_eq!(s.preview(), Ok(44.));
        enter(&mut s, "7");
        assert_eq!(s.expression, "7");
        assert_eq!(s.ans(), Some(44.));
    }

    #[test]
    fn recover_without_losing_the_last_value() {
        let mut s = Session::default();
        enter(&mut s, "6*7");
        s.commit().unwrap();
        for invalid in ["sqrt(", "sqrt(-1)", "1/0", "exp(1000)"] {
            enter(&mut s, invalid);
            assert!(s.preview().is_err());
            assert!(s.commit().is_err());
            assert_eq!(s.expression, invalid);
            assert_eq!(s.ans(), Some(42.));
            assert_eq!(s.history.len(), 1);
            s.clear();
        }
        enter(&mut s, "Ans/6");
        s.commit().unwrap();
        assert_eq!(s.ans(), Some(7.));
    }

    #[test]
    fn keep_precision_and_recall_mode() {
        let mut s = Session::default();
        enter(&mut s, "1/3");
        s.commit().unwrap();
        enter(&mut s, "*3");
        assert_eq!(s.preview(), Ok(1.));
        s.angle = Angle::Radians;
        s.commit().unwrap();
        s.recall(1);
        assert_eq!(s.expression, "1/3");
        assert_eq!(s.angle, Angle::Degrees);
        assert_eq!(s.ans(), Some(1.));
    }
}
