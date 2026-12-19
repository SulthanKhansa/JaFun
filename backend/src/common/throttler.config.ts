export const NAMA_THROTTLER_MENIT = 'perMenit';
export const NAMA_THROTTLER_HARI = 'perHari';

/**
 * Konfigurasi throttler global.
 * `default` mewarisi perilaku lama (10/menit untuk endpoint auth).
 * `perMenit` dan `perHari` berdefault sangat longgar; endpoint terautentikasi
 * meng-override-nya lewat @Throttle dan memakai UserThrottlerGuard per user.
 */
export const THROTTLER_APP = [
  { name: 'default', ttl: 60_000, limit: 10 },
  { name: NAMA_THROTTLER_MENIT, ttl: 60_000, limit: 1_000_000 },
  { name: NAMA_THROTTLER_HARI, ttl: 86_400_000, limit: 1_000_000 },
];
