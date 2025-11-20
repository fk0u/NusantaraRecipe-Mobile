# Nusantara Recipe - Resep Indonesia 🇮🇩

Aplikasi Flutter untuk menjelajahi resep masakan Indonesia dari Sabang sampai Merauke. Aplikasi ini menyediakan koleksi 20+ resep otentik dengan informasi lengkap termasuk bahan, langkah memasak, durasi, dan rating.

## ✨ Fitur Utama

### 📱 Multi Halaman dengan Navigation
- **Home** - Jelajahi resep dengan filter kategori dan pencarian
- **Favorites** - Simpan dan akses resep favoritmu
- **About** - Informasi tentang aplikasi dan developer

### 🎨 UI/UX yang Menarik
- **Design Responsif** - Tampilan optimal di mobile, tablet, dan web (No Overflow!)
- **Material Design 3** - Menggunakan design system terbaru
- **Custom Theme** - Warna khas Indonesia (merah cabai, hijau, kunyit)
- **Smooth Navigation** - Bottom navigation bar untuk navigasi mudah
- **Hero Animations** - Transisi gambar yang smooth antar halaman
- **Scale Animations** - Animasi muncul untuk recipe cards
- **Custom Snackbar** - Feedback visual yang menarik

### 🔍 Fitur Pencarian & Filter Advanced
- **Real-time Search** - Cari resep berdasarkan nama atau daerah
- **5 Kategori Filter**:
  - Semua Resep
  - Resep Pedas
  - Cepat Saji (≤30 menit)
  - Tradisional (≥45 menit)
  - Penutup (dessert)
- **Smart Sorting** - Urutkan berdasarkan:
  - Rating Tertinggi
  - Nama A-Z
  - Waktu Memasak Tercepat
- **Pull to Refresh** - Refresh data dengan swipe down

### 💾 Sistem Favorit
- Simpan resep favorit secara lokal
- Akses cepat ke resep yang disimpan
- Persistent storage menggunakan SharedPreferences
- Visual feedback saat menambah/hapus favorit
- Pull to refresh untuk update data

### 📖 Detail Resep Lengkap
- Gambar resep berkualitas tinggi dengan Hero animation
- Informasi lengkap (durasi, porsi, rating, tingkat kepedasan)
- Daftar bahan-bahan terstruktur
- Langkah memasak bertahap dan mudah diikuti
- Tombol favorit dengan feedback visual

## 🧰 Teknologi & Widget

### Stateless Widget
- `ResepIndonesiaApp` - Main app widget
- `_FavoriteRecipeCard` - Card untuk favorit
- `_RecipeInfoRow` - Info row component
- `_FeatureItem` - Feature item di About page
- `_InfoRow` - Info row di About page
- `_TechChip` - Technology chip
- `_InfoBadge` - Badge untuk info resep
- `_DescriptionSection` - Section deskripsi
- `_IngredientsSection` - Section bahan
- `_IngredientItem` - Item bahan
- `_CookingStepsSection` - Section langkah memasak
- `_CookingStepItem` - Item langkah
- `AboutPage` - Halaman tentang aplikasi

### Stateful Widget
- `HomePage` - Halaman utama dengan search, filter, dan sorting
- `FavoritesPage` - Halaman favorit dengan pull-to-refresh
- `DetailPage` - Halaman detail resep dengan loading state
- `MainNavigation` - Bottom navigation dengan state management
- `RecipeGrid` - Grid responsif dengan animation
- `FavoriteButton` - Toggle favorite dengan state
- `ShimmerLoading` - Loading animation component

### Advanced Features
- **Hero Animation** - Transisi smooth untuk gambar resep
- **TweenAnimationBuilder** - Scale animation untuk cards
- **RefreshIndicator** - Pull to refresh functionality
- **PopupMenuButton** - Sorting options menu
- **Custom Snackbar** - Feedback visual yang menarik
- **LayoutBuilder** - Responsive breakpoints
- **SingleTickerProviderStateMixin** - Animation controller
- `RecipeGrid` - Grid responsif untuk resep
- `FavoriteButton` - Tombol favorit dengan state

### Fitur Responsif
- `LayoutBuilder` untuk adaptive layout
- Grid responsif (2-4 kolom tergantung lebar layar)
- Padding dan font size yang menyesuaikan
- Max width constraint untuk layar besar

### Dependencies
```yaml
dependencies:
  flutter:
    sdk: flutter
  cupertino_icons: ^1.0.2
  google_fonts: ^6.1.0
  http: ^1.6.0
  shared_preferences: ^2.1.1
```

## 🚀 Cara Menjalankan

### Prerequisites
- Flutter SDK (>=2.17.0 <4.0.0)
- Dart SDK
- Android Studio / VS Code dengan Flutter extension

### Instalasi
```powershell
# Clone repository
git clone <repository-url>
cd NusantaraRecipe

# Install dependencies
flutter pub get

# Run aplikasi
flutter run
```

### Build untuk Production
```powershell
# Android
flutter build apk --release

# Web
flutter build web

# Windows
flutter build windows
```

## 📁 Struktur Proyek

```
lib/
├── main.dart                   # Entry point aplikasi
├── theme.dart                  # Theme & color configuration
├── models/
│   └── recipe.dart            # Model Recipe & mock data (20 resep)
├── pages/
│   ├── home_page.dart         # Halaman utama dengan search & sort (Stateful)
│   ├── detail_page.dart       # Detail resep dengan Hero animation (Stateful)
│   ├── favorites_page.dart    # Halaman favorit dengan refresh (Stateful)
│   └── about_page.dart        # Tentang aplikasi (Stateless)
├── widgets/
│   ├── main_navigation.dart   # Bottom navigation (Stateful)
│   ├── recipe_grid.dart       # Grid responsif dengan animation (Stateful)
│   ├── custom_snackbar.dart   # Custom snackbar component (Stateless)
│   └── shimmer_loading.dart   # Shimmer loading effect (Stateful)
└── services/
    ├── api_service.dart       # Service untuk API (future)
    └── favorites_service.dart # Local storage untuk favorit
```

## 🎯 Kriteria Submission Dicoding

### ✅ Widget yang Digunakan
- [x] **Stateless Widget** - 15+ widgets (AboutPage, _FeatureItem, _InfoRow, dll)
- [x] **Stateful Widget** - 8+ widgets (HomePage, FavoritesPage, DetailPage, dll)
- [x] **Row & Column** - Layout untuk info cards
- [x] **Container** - Styling dan padding
- [x] **Text** - Konten dinamis
- [x] **Image** - Network images dengan Hero animation
- [x] **Button** - IconButton, ChoiceChip, FavoriteButton
- [x] **GridView** - Recipe grid dengan LayoutBuilder
- [x] **ListView** - Ingredients & steps list
- [x] **Navigation** - Multi-page dengan BottomNavigationBar
- [x] **Input** - TextField untuk search
- [x] **SharedPreferences** - Local storage untuk favorites

### ✅ Fitur Tambahan
- [x] **No Overflow** - Semua layout responsif 100%
- [x] **Hero Animation** - Transisi gambar smooth
- [x] **Pull to Refresh** - Refresh data
- [x] **Sorting** - Multiple sort options
- [x] **Real-time Search** - Instant search results
- [x] **Custom Animations** - Scale, fade, shimmer effects
- [x] **Custom Snackbar** - Beautiful feedback

## 👨‍💻 Developer

**Al Ghani Desta Setyawan**  
GitHub: [@fk0u](https://github.com/fk0u)  
© 2025 Nusantara Recipe

---

*Dibuat dengan ❤️ untuk melestarikan kuliner Indonesia*
| `limit`    | set limit of result **note** make sure you set limit below of 10 |


### Endpoint Usage

**Base Url** : `https://masak-apa.tomorisakura.vercel.app`

| Endpoint | Usage | Example |
|----------|-------|---------|
| new recipes | `/api/recipes` | - |
| new recipes by page | `/api/recipes/:page` | `/api/recipes/1` |
| new recipes limit | `/api/recipes-length/?limit=size` | `/api/recipes-length/?limit=5` |
| recipes by category | `/api/category/recipes/:key` | `/api/category/recipes/masakan-hari-raya` |
| recipes category | `/api/category/recipes` | - |
| recipe detail | `/api/recipe/:key` | - |
| search recipes | `/api/search/?q=parameter` | `/api/search/?q=coto` |
| article categorys | `/api/category/article` | - |
| article by category | `/api/category/article/:key` | `/api/category/article/makanan-gaya-hidup` |
| article | `/api/articles/new` | - |
| article detail | `/api/article/:tag/:key` | `/api/article/makanan-gaya-hidup/papeda-dan-masakan-indonesia-timur` |

