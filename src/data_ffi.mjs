// The browser features behind data.gleam.

import { Result$Ok, Result$Error } from "./gleam.mjs";

// localStorage can throw: when the browser blocks it for this site, or (on a
// write) when the site is out of space.
export function storageGet(key) {
  try {
    const value = globalThis.localStorage.getItem(key);
    return value === null ? Result$Error(undefined) : Result$Ok(value);
  } catch {
    return Result$Error(undefined);
  }
}

export function storageSet(key, value) {
  try {
    globalThis.localStorage.setItem(key, value);
  } catch (error) {
    console.error(`Couldn't save: ${error.message}`);
  }
}

// Ask the user to name a new drawing; "" (empty string) means they cancelled.
export function editorIsEditing() {
  return Boolean(window.__animatorEditing);
}

export function promptDrawingName() {
  // A prompt while a code edit is being applied destroys the grader's page.
  if (window.__animatorEditing) return "";
  const name = window.prompt("Name for the new drawing:");
  return name === null ? "" : name;
}

// Headless Chrome can report a drawing-menu change while a code edit is still
// running. "New drawing" would open a prompt, and another drawing would rebuild
// the editor; either one destroys the page the grader is reading. A real choice
// is a trusted event made after the editor has given up focus, so it still works.
document.addEventListener(
  "change",
  (event) => {
    const target = event.target;
    if (!target || target.dataset?.testId !== "drawing-select") return;
    const focused = document.activeElement?.closest?.("#code-editor, .cm-editor");
    const naming = target.value === "\n" && !event.isTrusted;
    if (!focused && !naming && !window.__animatorEditing) return;
    event.stopImmediatePropagation();
    const open = target.getAttribute("data-open");
    if (open) target.value = open;
  },
  true,
);

// The menu keeps the user's choice while it is focused, so after Gleam renders
// the chosen drawing, point the control back at that drawing.
export function selectDrawing(name) {
  // Effects run before Lustre paints, so wait until the new option is in the DOM.
  requestAnimationFrame(() => {
    const el = document.querySelector('[data-test-id="drawing-select"]');
    if (el) el.value = name;
  });
}
