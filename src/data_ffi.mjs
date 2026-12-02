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

// True while a code edit is still being applied, including the menu event that
// the edit itself can cause. Nothing here runs at import time: the Gleam tests
// load this file in Node, where `document` does not exist.
export function editorIsEditing() {
  return Boolean(globalThis.__animatorEditing);
}

// The shape slider's current value. Read when an edit is drawn, so the drawing
// uses the number on screen rather than the number from when the editor opened.
export function shapeSlider() {
  const el = globalThis.document?.querySelector?.(
    '[data-test-id="shape-slider"]',
  );
  const n = el ? Number(el.value) : 10;
  return Number.isFinite(n) ? n | 0 : 10;
}

// Ask the user to name a new drawing; "" (empty string) means they cancelled.
export function promptDrawingName() {
  if (globalThis.__animatorEditing) return "";
  const name = window.prompt("Name for the new drawing:");
  return name === null ? "" : name;
}

// The menu keeps the user's choice while it is focused, so after Gleam renders
// the chosen drawing, point the control back at that drawing.
export function selectDrawing(name) {
  // Effects run before Lustre paints, so wait until the new option is in the DOM.
  requestAnimationFrame(() => {
    const el = document.querySelector('[data-test-id="drawing-select"]');
    if (el) el.value = name;
  });
}
