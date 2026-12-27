registerProcessor("tap", class extends AudioWorkletProcessor { process(i) { const c = i[0]; if (c.length) this.port.postMessage([currentFrame, c.map(x => x.slice())]); return true; } });
