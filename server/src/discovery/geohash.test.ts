import { describe, expect, it } from 'vitest';

import { coarsenLocation, isValidCoordinate } from './geohash.js';

describe('location coarsening', () => {
  it('maps input to the center of a fixed geohash cell', () => {
    const result = coarsenLocation(37.7749, -122.4194);

    expect(result.geohash).toHaveLength(7);
    expect(result.geohash).toBe('9q8yyk8');
    expect(result.latitude).not.toBe(37.7749);
    expect(result.longitude).not.toBe(-122.4194);
    expect(coarsenLocation(37.77491, -122.41939).geohash).toBe(
      result.geohash,
    );
  });

  it('rejects non-finite and out-of-range coordinates', () => {
    expect(isValidCoordinate(Number.NaN, 0)).toBe(false);
    expect(isValidCoordinate(91, 0)).toBe(false);
    expect(isValidCoordinate(0, -181)).toBe(false);
    expect(isValidCoordinate(90, 180)).toBe(true);
  });
});
