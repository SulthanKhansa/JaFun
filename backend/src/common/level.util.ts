/**
 * Aturan level & label hasil belajar.
 * Level naik tiap 400 poin: 0-399 -> Lv 1, 400-799 -> Lv 2, dst.
 */
export function getLevel(totalPoin: number): number {
  return Math.max(1, Math.floor(totalPoin / 400) + 1);
}

export function getPoinSampaiLevelBerikutnya(totalPoin: number): number {
  const poinDiLevel = totalPoin % 400;
  return poinDiLevel === 0 ? 400 : 400 - poinDiLevel;
}

/**
 * Label mengikuti data contoh dashboard guru:
 * 1250/1100 -> Mahir, 950 -> Ceroboh, 600 -> Butuh Bimbingan.
 */
export function getLevelLabel(totalPoin: number): string {
  if (totalPoin >= 1000) return 'Mahir';
  if (totalPoin >= 750) return 'Ceroboh';
  return 'Butuh Bimbingan';
}
