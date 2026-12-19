enum AppLanguage { id, en }

class AppStrings {
  const AppStrings(this.lang);

  final AppLanguage lang;

  bool get isEn => lang == AppLanguage.en;

  String get appTitle => 'Petty Cash Management';

  // Navigation
  String get navHome => isEn ? 'Home' : 'Beranda';
  String get navKasbon => isEn ? 'Team Advance' : 'Kasbon Tim';
  String get navTalangan => isEn ? 'Personal' : 'Talangan';
  String get navHistory => isEn ? 'History' : 'Riwayat';
  String get navReport => 'Report';
  String get navBackup => 'Backup';

  // Landing Page
  String get landingSubtitle => isEn
      ? 'Core data stays safely on your phone. Google Sheets & Drive are ready for backup and sharing.'
      : 'Data utama tersimpan aman di HP-mu. Google Sheets & Drive siap sebagai backup dan berbagi laporan.';
  String get landingFeature1Title =>
      isEn ? 'Offline Core on Phone' : 'Core Offline di HP';
  String get landingFeature1Sub => isEn
      ? 'Record daily transactions anytime without waiting for internet.'
      : 'Pencatatan cepat kapan saja tanpa harus menunggu internet.';
  String get landingFeature2Title =>
      isEn ? 'Office & Personal Separated' : 'Uang Kantor & Pribadi Terpisah';
  String get landingFeature2Sub => isEn
      ? 'Track Office Cash, Team Advances, and Personal Advances clearly.'
      : 'Pantau Kas Kantor, Kasbon Tim, dan Talangan Pribadi dengan jelas.';
  String get landingFeature3Title =>
      isEn ? 'Backup & Share via Google Sheets' : 'Backup & Share ke Google Sheets';
  String get landingFeature3Sub => isEn
      ? 'Back up records and receipt photos to Google Drive and share reports.'
      : 'Cadangkan data & foto nota ke Google Drive dan bagikan ke finance.';
  String get signInGoogle =>
      isEn ? 'Sign in with Google' : 'Masuk dengan Google';
  String get continueLocal =>
      isEn ? 'Continue Local Mode (Phone)' : 'Lanjut Mode Lokal (Simpan di HP)';

  // Dashboard
  String get officeCashTitle =>
      isEn ? 'Office Cash on Hand' : 'Kas Kantor di Tanganmu';
  String get officeCashHint => isEn
      ? 'Office cash that should currently be in your wallet/envelope'
      : 'Uang kantor yang seharusnya ada di dompet/amplopmu saat ini';
  String get checkPhysical => isEn ? 'Cash Count' : 'Cek Fisik';
  String get teamCashTitle => isEn ? 'Cash with Team' : 'Uang di Tim';
  String get activeKasbonCountLabel => isEn ? 'active' : 'aktif';
  String get personalAdvanceTitle =>
      isEn ? 'Personal Advance' : 'Talangan Pribadi';
  String get needsReimburse =>
      isEn ? 'Needs office reimburse' : 'Perlu diganti kantor';
  String get allClear => isEn ? 'All clear' : 'Aman, tidak ada';
  String get quickActions => isEn ? 'Quick Actions' : 'Aksi Cepat';
  String get receiveCash => isEn ? 'Receive' : 'Terima Cash';
  String get expense => isEn ? 'Expense' : 'Belanja';
  String get kasbon => isEn ? 'Advance' : 'Kasbon';
  String get quickDraft => isEn ? 'Quick Note' : 'Catat Kilat';
  String get recentActivity => isEn ? 'Recent Activity' : 'Aktivitas Terbaru';
  String get seeAll => isEn ? 'See All' : 'Lihat Semua';
  String get noTransactions =>
      isEn ? 'No transactions yet.' : 'Belum ada catatan transaksi.';
  String get seedDemo =>
      isEn ? 'Load Sample Data' : 'Isi Data Contoh (Simulasi)';

  // Common Form Labels
  String get amountLabel => isEn ? 'Amount (Rp)' : 'Nominal (Rp)';
  String get fromLabel => isEn ? 'From (Sender / Source)' : 'Dari (Sumber Dana)';
  String get categoryLabel => isEn ? 'Category' : 'Kategori';
  String get noteLabel => isEn ? 'Description / Note' : 'Keterangan';
  String get dateTimeLabel => isEn ? 'Time' : 'Waktu';
  String get attachPhoto => isEn ? 'Attach Photo' : 'Lampirkan Foto';
  String get photoAttached => isEn ? 'Photo Attached' : 'Foto Terlampir';
  String get replacePhoto => isEn ? 'Replace Photo' : 'Ganti Foto';
  String get save => isEn ? 'Save' : 'Simpan';
  String get cancel => isEn ? 'Cancel' : 'Batal';
  String get delete => isEn ? 'Delete' : 'Hapus';
  String get edit => isEn ? 'Edit' : 'Edit';
  String get detail => isEn ? 'Detail' : 'Detail';
  String get officeCashSource => isEn ? 'Office Cash' : 'Kas Kantor';
  String get personalCashSource => isEn ? 'Personal Cash' : 'Uang Pribadi';

  // Category Settings
  String get manageCategories =>
      isEn ? 'Manage Categories' : 'Pengaturan Kategori';
  String get addCategory => isEn ? 'Add Category' : 'Tambah Kategori';
  String get newCategoryHint =>
      isEn ? 'New category name' : 'Nama kategori baru';

  // Kasbon
  String get teamKasbonTitle =>
      isEn ? 'Team Cash Advances' : 'Kasbon Anggota Tim';
  String get giveKasbon => isEn ? 'Give Advance' : 'Beri Kasbon';
  String get teamEmailLabel => isEn ? 'Team Member Email' : 'Email Anggota Tim';
  String get teamNameOptional =>
      isEn ? 'Name (optional)' : 'Nama (opsional)';
  String get reportUsage =>
      isEn ? 'Report Usage / Return' : 'Laporan Penggunaan / Pengembalian';
  String get usageBreakdownTitle =>
      isEn ? 'Expense Breakdown' : 'Penjelasan Penggunaan (Belanja)';
  String get addUsageItem =>
      isEn ? 'Add Expense Item' : 'Tambah Item Belanja';
  String get statusActive => isEn ? 'Active' : 'Berjalan';
  String get statusPendingReturn =>
      isEn ? 'Pending Return' : 'Tunggu Kembalian';
  String get statusSettled => isEn ? 'Settled' : 'Selesai';

  // Menu
  String get menuCategories =>
      isEn ? 'Manage Categories' : 'Atur Kategori Belanja';
  String get menuBackup =>
      isEn ? 'Google Drive Backup' : 'Backup Google Drive';
  String get menuLanguage => isEn ? 'Language: EN / ID' : 'Bahasa: ID / EN';

  // Report
  String get reportTitle => isEn ? 'Petty Cash Report' : 'Laporan Petty Cash';
  String get periodAll => isEn ? 'All Time' : 'Semua';
  String get periodMonth => isEn ? 'This Month' : 'Bulan Ini';
  String get periodWeek => isEn ? 'This Week' : 'Minggu Ini';
  String get periodToday => isEn ? 'Today' : 'Hari Ini';
  String get exportWa => isEn ? 'Copy WhatsApp' : 'Salin WhatsApp';
  String get exportExcel => isEn ? 'Copy Excel / Sheet' : 'Salin Excel / Sheet';
  String get exportPdf => isEn ? 'Generate PDF' : 'Buat / Cetak PDF';
  String get menuDemo => isEn ? 'Load Sample Data' : 'Isi Data Contoh';
  String get menuClear => isEn ? 'Clear All Data' : 'Kosongkan Semua Data';
  String get menuLanding =>
      isEn ? 'Back to Landing Page' : 'Kembali ke Landing Page';

  // Pockets / Custom Cards
  String get cardsTitle => isEn ? 'Cash & Advance Cards' : 'Kartu Kas & Dana';
  String get addCard => isEn ? 'Add Card' : 'Tambah Kartu';
  String get editCard => isEn ? 'Edit Card' : 'Edit Kartu';
  String get cardNameLabel => isEn ? 'Card Name' : 'Nama Kartu';
  String get cardTypeLabel => isEn ? 'Card Type' : 'Tipe Kartu';
  String get typeCashWallet =>
      isEn ? 'Cash / Bank Wallet' : 'Kas / Dompet / Bank';
  String get typeAdvance =>
      isEn ? 'Team / Vendor Advance' : 'Kasbon / Titipan';
  String get typeReimbursement =>
      isEn ? 'Personal / Reimburse' : 'Talangan / Reimburse';
  String get transfer => isEn ? 'Transfer' : 'Transfer';
  String get transferTitle =>
      isEn ? 'Transfer Between Cash Cards' : 'Pindah Saldo Antar Kas';
  String get fromCardLabel => isEn ? 'From Card' : 'Dari Kartu';
  String get toCardLabel => isEn ? 'To Card' : 'Ke Kartu';
  String get selectCardLabel => isEn ? 'Card / Source' : 'Pilih Kartu';
  String get allCards => isEn ? 'All Cards' : 'Semua Kartu';
}
