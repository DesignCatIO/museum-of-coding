import { CalculationError, evaluate, format, MAX_LENGTH } from './engine.js';
import { Scratchpad } from './scratchpad.js';

const pad = new Scratchpad();
const input = document.querySelector('#expression');
const result = document.querySelector('#result');
const tape = document.querySelector('#tape');
const draft = document.querySelector('#draft');
const modes = document.querySelectorAll('[data-mode]');

function showTape() {
  const fragment = document.createDocumentFragment();
  pad.tape.forEach(({ text, value, mode, line }, index) => {
    const button = document.createElement('button');
    button.dataset.index = index;
    button.title = text + ' = ' + format(value) + ' (' + mode + ')';
    for (const [tag, content] of [
      ['small', String(line).padStart(2, '0')], ['span', text],
      ['small', mode], ['strong', format(value)]
    ]) {
      const field = document.createElement(tag);
      field.textContent = content;
      button.append(field);
    }
    fragment.append(button);
  });
  tape.replaceChildren(fragment);
  document.querySelector('#count').textContent = String(pad.tape.length).padStart(2, '0');
}

function displayValue() {
  if (pad.error) return pad.error;
  if (pad.entry) return format(pad.entry.value);
  if (!pad.text.trim()) return '0';
  try {
    return format(evaluate(pad.text, pad.mode, pad.ans));
  } catch (error) {
    if (!(error instanceof CalculationError)) throw error;
    return pad.text.length > MAX_LENGTH ? error.message : '…';
  }
}

function refresh() {
  if (input.value !== pad.text) input.value = pad.text;
  const invalid = Boolean(pad.error) || pad.text.length > MAX_LENGTH;
  input.setAttribute('aria-invalid', invalid);
  result.textContent = displayValue();
  result.classList.toggle('error', invalid);
  result.classList.toggle('long', result.textContent.length > 12);
  for (const button of modes) {
    button.setAttribute('aria-pressed', button.dataset.mode === pad.mode);
  }
  tape.querySelector('[aria-current]')?.removeAttribute('aria-current');
  const selected = tape.children[pad.selected];
  if (selected) {
    selected.setAttribute('aria-current', 'true');
    selected.scrollIntoView({ block: 'nearest' });
  }
  draft.hidden = !pad.draft;
  document.querySelector('#hint').hidden = !!pad.draft;
}

function revise() {
  pad.edit(input.value);
  refresh();
}

function insert(value) {
  const { text, start, end } = pad.insertion(value, input.selectionStart, input.selectionEnd);
  input.setRangeText(text, start, end, 'end');
  revise();
}

function erase() {
  const end = input.selectionEnd;
  const start = input.selectionStart === end ? Math.max(0, end - 1) : input.selectionStart;
  input.setRangeText('', start, end, 'end');
  revise();
}

function calculate() {
  const previous = pad.line;
  pad.calculate();
  if (pad.line !== previous) showTape();
  refresh();
}

function browse(index) {
  pad.browse(index);
  refresh();
  input.setSelectionRange(input.value.length, input.value.length);
}

document.addEventListener('click', event => {
  const button = event.target.closest('button');
  if (!button) return;
  input.focus();
  const { insert: value, index, mode } = button.dataset;
  if (value) insert(value);
  else if (mode) {
    pad.setMode(mode);
    refresh();
  } else if (index !== undefined) browse(Number(index));
  else if (button === draft) browse(pad.tape.length);
  else if (button.id === 'clear') {
    pad.edit('');
    refresh();
  } else if (button.id === 'erase') erase();
  else if (button.id === 'equals') calculate();
});

input.addEventListener('input', revise);
input.addEventListener('pointerdown', () => {
  if (pad.committed) revise();
});
input.addEventListener('beforeinput', event => {
  if (pad.committed && event.cancelable && event.data && event.inputType.startsWith('insert')) {
    event.preventDefault();
    insert(event.data);
  }
});

document.addEventListener('keydown', event => {
  if (event.ctrlKey && event.key === 'w') {
    window.close();
    return;
  }
  if (event.isComposing || event.altKey || event.metaKey || event.ctrlKey) return;
  const key = event.key;
  if (key === 'Escape') {
    pad.edit('');
    input.focus();
  } else if (event.target instanceof HTMLButtonElement) {
    // Let the native button handle Space and Enter once.
    return;
  } else if (key === 'Enter' || key === '=') {
    event.preventDefault();
    calculate();
    return;
  } else if (key === 'ArrowUp' || key === 'ArrowDown') {
    pad.step(key === 'ArrowUp' ? -1 : 1);
    input.focus();
  } else {
    if (pad.committed && ['Home', 'End', 'ArrowLeft', 'ArrowRight'].includes(key)) revise();
    return;
  }
  event.preventDefault();
  refresh();
  input.setSelectionRange(input.value.length, input.value.length);
});
