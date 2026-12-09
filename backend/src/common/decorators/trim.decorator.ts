import { Transform } from 'class-transformer';

/**
 * Memangkas spasi di awal/akhir string sebelum validasi.
 * Tanpa ini, `@IsNotEmpty()` meloloskan nilai seperti "   ".
 */
export const Trim = () =>
  Transform(({ value }: { value: unknown }) =>
    typeof value === 'string' ? value.trim() : value,
  );
