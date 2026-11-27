const alphabet = '0123456789bcdefghjkmnpqrstuvwxyz';

export interface CoarseLocation {
  geohash: string;
  latitude: number;
  longitude: number;
}

export function coarsenLocation(
  latitude: number,
  longitude: number,
  precision = 7,
): CoarseLocation {
  let latMin = -90;
  let latMax = 90;
  let lonMin = -180;
  let lonMax = 180;
  let evenBit = true;
  let bit = 0;
  let character = 0;
  let geohash = '';

  while (geohash.length < precision) {
    if (evenBit) {
      const midpoint = (lonMin + lonMax) / 2;
      if (longitude >= midpoint) {
        character |= 1 << (4 - bit);
        lonMin = midpoint;
      } else {
        lonMax = midpoint;
      }
    } else {
      const midpoint = (latMin + latMax) / 2;
      if (latitude >= midpoint) {
        character |= 1 << (4 - bit);
        latMin = midpoint;
      } else {
        latMax = midpoint;
      }
    }

    evenBit = !evenBit;
    if (bit < 4) {
      bit += 1;
    } else {
      geohash += alphabet[character];
      bit = 0;
      character = 0;
    }
  }

  return {
    geohash,
    latitude: (latMin + latMax) / 2,
    longitude: (lonMin + lonMax) / 2,
  };
}

export function isValidCoordinate(
  latitude: number,
  longitude: number,
): boolean {
  return (
    Number.isFinite(latitude) &&
    Number.isFinite(longitude) &&
    latitude >= -90 &&
    latitude <= 90 &&
    longitude >= -180 &&
    longitude <= 180
  );
}
