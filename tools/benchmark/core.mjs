import { performance } from 'node:perf_hooks';
import { process_audio_config } from '../../playground/src/generated/moonmel.js';

const sampleRate = 16000;
const warmups = 8;
const trials = 21;
const melBands = 80;
const cepstralCoefficients = 13;

function benchmark({ seconds, fft, hop }) {
  const samples = Array.from({ length: sampleRate * seconds }, (_, i) => {
    const time = i / sampleRate;
    return 0.6 * Math.sin(2 * Math.PI * 440 * time) + 0.2 * Math.sin(2 * Math.PI * 1370 * time);
  });
  function analyze() {
    const result = JSON.parse(process_audio_config(
      samples, sampleRate, fft, hop, fft, melBands, cepstralCoefficients, true, 2,
    ));
    if (!result.success || result.n_frames !== Math.floor(samples.length / hop) + 1) {
      throw new Error(`Analysis failed or emitted an unexpected frame count for FFT ${fft}`);
    }
  }
  for (let i = 0; i < warmups; i++) analyze();
  const times = Array.from({ length: trials }, () => {
    const start = performance.now();
    analyze();
    return performance.now() - start;
  }).sort((a, b) => a - b);
  return {
    seconds, fft, hop,
    median_ms: times[Math.floor(trials / 2)],
    p95_ms: times[Math.ceil(trials * 0.95) - 1],
  };
}

console.log(JSON.stringify({
  runtime: process.version,
  platform: `${process.platform}/${process.arch}`,
  scope: 'Generated JS in Node, including binding validation, analysis, serialization and JSON parsing',
  sample_rate: sampleRate, mel_bands: melBands, mfcc: cepstralCoefficients, warmups, trials,
  cases: [
    benchmark({ seconds: 1, fft: 1024, hop: 256 }),
    benchmark({ seconds: 6, fft: 1024, hop: 256 }),
    benchmark({ seconds: 6, fft: 400, hop: 160 }),
  ],
}, null, 2));
