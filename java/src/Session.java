/** State shared by typed, pasted and on-screen input. The editor owns the text. */
final class Session {
    record Entry(String expression, Expression.Angle angle, double value) {}
    record Edit(int start, int length, String text) {}

    private Expression.Angle angle = Expression.Angle.DEG;
    private boolean committed;
    private double answer;

    Expression.Angle angle() {
        return angle;
    }

    void setAngle(Expression.Angle unit) {
        angle = unit;
    }

    Entry calculate(String text) {
        committed = false;
        answer = Expression.evaluate(text, angle, answer);
        committed = true;
        return new Entry(text, angle, answer);
    }

    String recall(Entry row) {
        committed = false;
        angle = row.angle();
        return row.expression();
    }

    Edit edit(int size, int start, int length, String text) {
        // Replacing a selection or working inside an expression always edits in place.
        if (committed && start == size && !text.isEmpty()) {
            if ("+-−*/×÷^!".indexOf(text.charAt(0)) >= 0) text = "Ans" + text;
            start = 0;
            length = size;
        }
        if (text.length() > Expression.MAX_LENGTH - size + length) {
            throw new IllegalArgumentException("Limit is " + Expression.MAX_LENGTH + " characters");
        }
        committed = false;
        return new Edit(start, length, text);
    }
}
