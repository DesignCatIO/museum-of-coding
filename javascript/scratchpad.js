import { CalculationError, evaluate } from './engine.js';

export class Scratchpad {
  tape = [];
  ans;
  mode = 'DEG';
  text = '';
  committed = false;
  error = '';
  selected = -1;
  draft;
  line = 0;

  get entry() {
    return this.tape[this.selected];
  }

  edit(text) {
    this.text = text;
    this.selected = -1;
    this.draft = undefined;
    this.committed = false;
    this.error = '';
  }

  // A click in the editor or caret motion explicitly starts revising a line.
  // Ordinary typing after Enter instead starts fresh or chains from Ans.
  insertion(text, start, end) {
    if (this.committed) {
      start = 0;
      end = this.text.length;
      if (/^[+\-−*/×÷^!]/.test(text)) text = 'Ans' + text;
    }
    return { text, start, end };
  }

  setMode(mode) {
    if (mode === this.mode) return;
    this.edit(this.text);
    this.mode = mode;
  }

  calculate() {
    if (this.committed || !this.text.trim()) return;
    try {
      const value = evaluate(this.text, this.mode, this.ans);
      this.tape.push({ text: this.text, mode: this.mode, value, line: ++this.line });
      if (this.tape.length > 100) this.tape.shift();
      this.ans = value;
      this.committed = true;
      this.selected = this.tape.length - 1;
      this.draft = undefined;
      this.error = '';
    } catch (error) {
      if (!(error instanceof CalculationError)) throw error;
      this.error = error.message;
    }
  }

  browse(index) {
    if (index < 0 || index > this.tape.length) return;
    if (index === this.tape.length) {
      if (this.draft) {
        Object.assign(this, this.draft);
        this.draft = undefined;
      }
      return;
    }
    this.draft ??= {
      text: this.text, mode: this.mode, selected: this.selected,
      committed: this.committed, error: this.error
    };
    this.selected = index;
    const { text, mode } = this.entry;
    this.text = text;
    this.mode = mode;
    this.committed = false;
    this.error = '';
  }

  step(direction) {
    this.browse((this.selected < 0 ? this.tape.length : this.selected) + direction);
  }
}
