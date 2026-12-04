/// Bagian tanaman yang dipindai.
///
/// Nilai `name` sengaja sama dengan nilai `organ` pada respons API
/// (`batang`/`buah`) dan dengan isi kolom `organ` di database.
enum PlantOrgan { batang, buah }

extension PlantOrganLabel on PlantOrgan {
  /// Label siap tampil, mis. "Batang".
  String get label => switch (this) {
        PlantOrgan.batang => 'Batang',
        PlantOrgan.buah => 'Buah',
      };
}
