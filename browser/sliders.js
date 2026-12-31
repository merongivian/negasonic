// The sliders of a song, each one before its slider(...) in the code. Moving one writes its number there.
const WIDTH = 104; // pixels, with some room at its right
let sliders = [];

// The editor makes a line again each time that something in it lights up, which would drop a slider that is being dragged. So
// they lie over the code, and `room` is the empty space in it that they cover.
function makeSlider(editor, { at, number, value, min, max, step }, onMove) {
  const position = ([line, ch]) => ({ line, ch }), space = document.createElement("span");
  Object.assign(space.style, { display: "inline-block", width: `${WIDTH}px` });
  // The mark has to stay while its number is replaced, also by hand.
  const written = editor.markText(...number.map(position), { inclusiveLeft: true, inclusiveRight: true, clearWhenEmpty: false });
  const room = editor.setBookmark(position(at), { widget: space });
  const input = Object.assign(document.createElement("input"), { type: "range", className: "slider", min, max, step, value, ariaLabel: "slider" });
  input.oninput = () => {
    const place = written.find();
    if (!place) return;
    editor.replaceRange(input.value, place.from, place.to, `*slider ${at}`); // the * makes each slider one step for undo
    onMove();
  };
  editor.getWrapperElement().querySelector(".CodeMirror-sizer").append(input);
  return { input, room, written };
}

// Puts them over their room again, after something changed the code. Their numbers can change by hand too.
export function placeSliders(editor) {
  sliders.forEach(({ input, room, written }) => {
    const place = room.find(), number = written.find();
    input.hidden = !place || !number;
    if (input.hidden) return;
    input.value = editor.getRange(number.from, number.to);
    const { left, top, bottom } = editor.charCoords(place, "local");
    Object.assign(input.style, { left: `${left - WIDTH}px`, top: `${top}px`, height: `${bottom - top}px`, width: `${WIDTH - 8}px` });
  });
}

// `again` is for a song that changed because of them. Then they stay, so that the one being dragged isn't dropped.
export function showSliders(editor, wanted, again, onMove) {
  if (again && wanted.length === sliders.length) return wanted.forEach(({ min, max, step }, i) => Object.assign(sliders[i].input, { min, max, step }));
  sliders.forEach(({ input, room, written }) => { input.remove(); room.clear(); written.clear(); });
  sliders = wanted.map(slider => makeSlider(editor, slider, onMove));
}
