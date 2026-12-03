const SAMPLE_LAYERS = {
  click: [[0, "click", 0.08, 1, 1]],
  tick: [[0, "click", 0.05, 1.3, 1]],
  stop: [[0, "snap", 0.2, 0.88, 1], [0, "gong", 0.22, 2, 0.2]],
  hit_row: [[0, "string", 0.42, 0, 1], [0.12, "string", 0.45, 4, 0.9], [0.24, "string", 0.7, 7, 0.85]],
  tam_tai: [[0.35, "string", 0.32, 0, 0.7], [0.43, "string", 0.34, 2, 0.7], [0.51, "string", 0.36, 4, 0.7], [0.59, "string", 0.38, 7, 0.75], [0.67, "string", 0.7, 9, 0.8], [0.67, "gong", 1.7, 1.12, 0.68]],
  miss: [[0, "string", 0.18, 0, 0.55], [0.14, "string", 0.28, -5, 0.75]],
  recruit: [[0, "whoosh", 0.18, 1.25, 0.25], [0.13, "string", 0.29, 0, 0.8], [0.25, "string", 0.43, 12, 1]],
  drop: [[0, "punch", 0.14, 0.85, 0.78], [0.014, "snap", 0.04, 1.2, 0.25]],
  pop: [[0, () => sweepTone(470, 145, 0.09, 0.7, 33)], [0.025, () => noise(0.07, "bp", 1400, 1, 0.24, 0.003, 480, 2)]],
  unlock: [[0, () => riser(0.16, 0.16, 650, 3100)], [0.13, "string", 0.24, 7, 0.68], [0.22, "string", 0.5, 14, 0.86]],
  sword: [[0, "whoosh", 0.22, 1.65, 1]],
  zap: [[0, () => noise(0.095, "hp", 2800, 0.7, 0.8, 0.001, 570, 2)], [0.008, () => sub(110, 57, 0.14, 0.27)], [0.065, () => buzz(0.15, 0.13)]],
  punch: [[0, "whoosh", 0.13, 1.9, 0.38], [0.08, "punch", 0.22, 0.95, 1]],
  heal: [[0, () => pad([P.C4, P.G4], 0.85, 0.32, 0.19, 1050, 0.55)], [0.16, () => soft(P.E5, 0.43, 0.24)], [0.29, () => soft(P.G5, 0.49, 0.24)], [0.42, () => soft(P.C6, 0.52, 0.19)]],
  claw: [[0, () => noise(0.07, "bp", 2300, 0.75, 0.78, 0.001, 460, 1.7)], [0.047, () => noise(0.09, "bp", 1350, 0.75, 0.55, 0.001, 330, 1.7)]],
  unit_die: [[0, () => thump(115, 43, 0.24, 0.64)], [0.045, () => noise(0.44, "bp", 680, 0.8, 0.26, 0.035, 180, 2)], [0.11, () => soft(P.D4 / 2, 0.56, 0.22, 0.04)]],
  leak: [[0, () => drum(164, 91, 0.17, 0.85)], [0.155, () => drum(196, 115, 0.23, 0.98)], [0.17, () => noise(0.10, "bp", 870, 1, 0.24, 0.002, 510, 2)]],
  wave_start: [[0.02, "gong", 1.54, 0.83, 0.9]],
  ult: [[0, () => riser(0.54, 0.44, 210, 3800)], [0.52, () => sub(104, 37, 0.63, 0.9)], [0.52, () => noise(0.54, "bp", 2300, 0.85, 0.55, 0.004, 170, 2)]],
  win: [
    [0, () => thump(125, 66, 0.19, 0.24)],
    [0.035, () => pad([P.C4, P.G4, P.C5], 0.66, 0.38, 0.09, 1550, 0.44)],
    [0.085, () => noise(0.48, "bp", 2850, 0.7, 0.095, 0.065, 850, 1.8)],
  ],
  boss_appear: [[0, () => thump(73, 38, 0.22, 0.9)], [0.23, () => thump(64, 35, 0.18, 0.6)], [0.62, () => thump(73, 37, 0.24, 0.9)], [0.78, () => riser(0.42, 0.25, 100, 900)], [1.18, "gong", 1.55, 0.74, 0.8]],
};

const SAMPLE_UNDERLAY = { tam_tai: 0.25, punch: 0.35, wave_start: 0.55 };
const SAMPLE_REVERB = { sword: 0, win: 0.08, leak: 0, claw: 0, drop: 0, pop: 0.04, zap: 0.04 };
const decodedSamples = new Map();

function decodeSample(name) {
  if (!decodedSamples.has(name)) {
    const bytes = Uint8Array.from(atob(SFX_SAMPLE_DATA[name]), char => char.charCodeAt(0));
    const pending = ctx.decodeAudioData(bytes.buffer).then(buffer => {
      const channels = Array.from({length: buffer.numberOfChannels}, (_, i) => buffer.getChannelData(i));
      const mono = Float32Array.from(channels[0], (_, i) => channels.reduce((sum, channel) => sum + channel[i], 0) / channels.length);
      let peak = 0;
      for (const value of mono) peak = Math.max(peak, Math.abs(value));
      if (!peak) throw new Error("Empty sample: " + name);
      const onset = mono.findIndex(value => Math.abs(value) >= Math.min(0.018, peak * 0.06));
      const samples = mono.subarray(Math.max(0, onset - Math.round(buffer.sampleRate * 0.002)));
      return { samples, sampleRate: buffer.sampleRate, peak };
    });
    decodedSamples.set(name, pending);
    pending.catch(() => decodedSamples.delete(name));
  }
  return decodedSamples.get(name);
}

function sampleLayer({samples, sampleRate, peak}, length, rate, volume) {
  const step = rate * sampleRate / SR;
  const frames = Math.max(0, Math.min(Math.round(length * SR), Math.floor((samples.length - 1) / step)));
  const fadeIn = Math.round(SR * 0.002);
  const fadeOut = Math.max(1, Math.min(Math.round(SR * 0.055), Math.round(frames * 0.24)));
  return Float32Array.from({length: frames}, (_, i) => {
    const position = i * step, index = Math.floor(position);
    const value = samples[index] + (samples[index + 1] - samples[index]) * (position - index);
    return value * volume / peak * Math.min(1, i / fadeIn, (frames - 1 - i) / fadeOut);
  });
}

async function prepareSamples(keys) {
  await Promise.all([...new Set(keys)].filter(key => SAMPLE_LAYERS[key] && !cache.sample[key]).map(async key => {
    const recipe = SAMPLE_LAYERS[key];
    const parts = await Promise.all(recipe.map(async ([, name, duration, rate, volume]) => {
      if (typeof name === "function") return name();
      const speed = name === "string" ? 2 ** (rate / 12) : rate;
      return sampleLayer(await decodeSample(name), duration, speed, volume);
    }));
    const offsets = recipe.map(([offset]) => offset);
    if (SAMPLE_UNDERLAY[key]) {
      parts.push(gain(NEW[key](), SAMPLE_UNDERLAY[key]));
      offsets.push(0);
    }
    const data = normalize(mix(parts, offsets, SR), key);
    const buffer = ctx.createBuffer(1, data.length, SR);
    buffer.getChannelData(0).set(data);
    cache.sample[key] = buffer;
  }));
}
