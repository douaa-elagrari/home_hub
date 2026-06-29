import 'package:flutter/material.dart';
import 'package:homehub/data/repositories/agency_repo.dart';
import '../../utils/utils.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;
  final TextEditingController _searchController = TextEditingController();
  String selectedCategory = "Services";
  String? selectedSubcategory;
  List<dynamic> filteredList = [];
  List<Agency> agenciesList = [];

  // Map to translate localized category names to internal ones
  final Map<String, String> _categoryTranslations = {
    'Services': 'Services',
    'خدمات': 'Services',
    'Services': 'Services',
    'Products': 'Products',
    'Produits': 'Products',
    'منتجات': 'Products',
    'Agencies': 'Agencies',
    'Agences': 'Agencies',
    'وكالات': 'Agencies',
  };

  @override
  void initState() {
    super.initState();
    _setCategory(selectedCategory);
    loadAgenciesFromDB();

    // Add search listener for live filtering
    _searchController.addListener(() {
      if (_searchController.text.isNotEmpty) {
        _filterSearch(_searchController.text);
      } else {
        // If search is cleared, show all items for current category
        _setCategory(selectedCategory);
      }
    });
  }

  Future<void> loadAgenciesFromDB() async {
    agenciesList = await AgencyDBRepo().getAllAgencies();
    if (selectedCategory == "Agencies") {
      filteredList = agenciesList;
    }
    setState(() {});
  }

  void _filterSearch(String query) {
    final q = query.toLowerCase();

    setState(() {
      if (selectedCategory == "Services") {
        filteredList = services
            .where(
              (s) =>
                  s.title.toLowerCase().contains(q) ||
                  s.name.toLowerCase().contains(q),
            )
            .toList();
      } else if (selectedCategory == "Products") {
        filteredList = products
            .where(
              (p) =>
                  p.name.toLowerCase().contains(q) ||
                  p.price.toLowerCase().contains(q),
            )
            .toList();
      } else {
        filteredList = agenciesList
            .where(
              (a) =>
                  a.title.toLowerCase().contains(q) ||
                  a.location.toLowerCase().contains(q),
            )
            .toList();
      }
    });
  }

  void _setCategory(String categoryText) {
    // Convert the category text to internal representation
    String internalCategory = _categoryTranslations[categoryText] ?? "Services";

    setState(() {
      selectedCategory = internalCategory;
      selectedSubcategory = null;

      if (internalCategory == "Services") {
        filteredList = services;
      } else if (internalCategory == "Products") {
        filteredList = products;
      } else {
        filteredList = agenciesList;
      }
    });

    // If there's search text, filter immediately
    if (_searchController.text.isNotEmpty) {
      _filterSearch(_searchController.text);
    }
  }

  // Helper to check if a button should be selected
  bool _isCategorySelected(String buttonText) {
    String internalCategory = _categoryTranslations[buttonText] ?? "Services";
    return internalCategory == selectedCategory;
  }

  void _onNavBarTap(int index) {
    setState(() => _selectedIndex = index);
  }

  List<Widget> get pages => [
    HomScreen(),
    _buildHomeTab(),
    LikesTab(likedItems: likedItems, username: 'Douaa Elagrari'),
    Myprofile(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: pages[_selectedIndex],
      bottomNavigationBar: CustomBottomNavBar(
        selectedIndex: _selectedIndex,
        onTap: _onNavBarTap,
      ),
    );
  }

  Widget _buildHomeTab() {
    final loc = AppLocalizations.of(context)!;

    return SingleChildScrollView(
      child: Column(
        children: [
          HomeHeader(
            searchController: _searchController,
            onSearch: _filterSearch,
          ),
          const SizedBox(height: 20),

          // Category buttons with proper selection logic
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _categoryBtn(loc.services),
              const SizedBox(width: 12),
              _categoryBtn(loc.products),
              const SizedBox(width: 12),
              _categoryBtn(loc.agencies),
            ],
          ),
          const SizedBox(height: 20),

          // Content display
          _buildContent(),
        ],
      ),
    );
  }

  Widget _buildContent() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: selectedCategory == "Products"
          ? _buildProductGrid()
          : Column(
              children: filteredList.map((item) {
                if (selectedCategory == "Services") {
                  return JobCard(professional: item);
                } else {
                  return AgencyCard(agency: item);
                }
              }).toList(),
            ),
    );
  }

  Widget _buildProductGrid() {
    if (filteredList.isEmpty) {
      return const Center(
        child: Text('No products found', style: TextStyle(fontSize: 16)),
      );
    }

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: filteredList.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisExtent: 250,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
      ),
      itemBuilder: (_, i) => ProductCard(product: filteredList[i]),
    );
  }

  Widget _categoryBtn(String text) {
    bool selected = _isCategorySelected(text);

    return OutlinedButton(
      onPressed: () => _setCategory(text),
      style: OutlinedButton.styleFrom(
        side: BorderSide(
          color: selected ? const Color(0xFF004E98) : Colors.grey,
          width: 2,
        ),
        backgroundColor: selected
            ? const Color(0xFF004E98).withOpacity(0.1)
            : const Color(0xFFE2E2E2),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontWeight: FontWeight.w600,
          color: selected ? const Color(0xFF004E98) : Colors.black,
        ),
      ),
    );
  }
}
