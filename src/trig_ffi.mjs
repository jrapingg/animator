// Degrees to an integer thousandth of sine or cosine. Drawings stay in ints:
// `300 * sin(t) / 1000` is 300 times the real sine.
export function milli(degrees, sine) {
  const radians = (degrees * Math.PI) / 180;
  const value = sine ? Math.sin(radians) : Math.cos(radians);
  return Math.round(value * 1000);
}

export function sin(radians) {
  return Math.sin(radians);
}

export function cos(radians) {
  return Math.cos(radians);
}
