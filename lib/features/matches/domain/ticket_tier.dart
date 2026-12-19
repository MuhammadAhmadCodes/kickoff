/// Ticket categories, from the best seats to the cheapest.
enum TicketTier {
  vip(
    label: 'VIP Lounge',
    description: 'Padded seats, hospitality lounge and the best view.',
    basePrice: 12000,
  ),
  premium(
    label: 'Premium',
    description: 'Covered stand close to the halfway line.',
    basePrice: 7500,
  ),
  standard(
    label: 'Standard',
    description: 'Great atmosphere with a clear view of the pitch.',
    basePrice: 4500,
  ),
  economy(
    label: 'Economy',
    description: 'Behind the goals, with the loudest supporters.',
    basePrice: 2000,
  );

  const TicketTier({
    required this.label,
    required this.description,
    required this.basePrice,
  });

  final String label;
  final String description;

  /// Price in rupees for a match with a price multiplier of 1.0.
  final int basePrice;
}
