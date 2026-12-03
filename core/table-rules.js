export const TableRules = Object.freeze({
  sector: 18,
  colors: ['السماوي', 'الوردي', 'البنفسجي', 'العنبر', 'النعناعي', 'المرجان'],
  partner: (seat, seats) => (seat + seats / 2) % seats,
  trackLength: (seats) => seats * 18,
});
