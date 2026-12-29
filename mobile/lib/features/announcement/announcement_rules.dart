/// Aturan murni popup Pengumuman; sama dengan `web/src/lib/announcement.ts`.
library;

const kAnnouncementExcludedPrefixes = ['/baca', '/admin', '/auth'];

const kAnnouncementMessage1 =
    'Aplikasi masih dalam tahap pengembangan. Kritik dan saran silakan tuliskan di tab Komunitas > Ulasan.';

const kAnnouncementMessage2 =
    'Daftar komik akan dilengkapi secara bertahap (Coming Soon).';

bool isAnnouncementExcluded(String path) =>
    kAnnouncementExcludedPrefixes.any(
      (prefix) => path == prefix || path.startsWith('$prefix/'),
    );

bool isReviewTabPath(String path, String? tab) =>
    path == '/komunitas' && tab == 'ulasan';
