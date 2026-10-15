class Env {
  static const apiBase = 'https://jaba-waba-delivery.vercel.app';
  static const riderApiBase = 'https://jaba-waba-delivery.vercel.app';
  // NOTE: Google Maps/Places key removed from the client. All Places calls now
  // route through the backend proxy (/api/places/*) so the key never ships in the binary.
  static const whatsappNumber = '254729844064';
  static const mpesaTill = '9209769';
}
