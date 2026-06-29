import 'package:flutter/material.dart';
import 'package:homehub/data/repositories/agency_repo.dart';
import 'package:homehub/logic/cubit/myproprofile_cubit.dart';
import 'package:homehub/presentation/widgets/custom_bottom_nav_pro.dart';
import '../../utils/utils.dart';

class HomeScreenPro extends StatefulWidget {
  const HomeScreenPro({super.key});

  @override
  State<HomeScreenPro> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreenPro> {
  int _selectedIndex = 0;
  final TextEditingController _searchController = TextEditingController();

  String selectedCategory = "Services";
  String? selectedSubcategory;

  List<dynamic> filteredList = [];
  List<dynamic> agenciesList = []; // dynamic list of agencies

  @override
  void initState() {
    super.initState();
    filteredList = services; // default category
    loadAgenciesFromDB();

    // Live search listener
    _searchController.addListener(() {
      _filterSearch(_searchController.text);
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // ----------------- LOAD AGENCIES -----------------
  Future<void> loadAgenciesFromDB() async {
    final agencies = await AgencyDBRepo().getAllAgencies();
    setState(() {
      agenciesList = agencies;
      // Filter immediately if Agencies category or user typed query
      if (selectedCategory == "Agencies") {
        _filterSearch(_searchController.text);
      }
    });
  }

  // ----------------- SEARCH -----------------
  void _filterSearch(String query) {
    final q = query.trim().toLowerCase();

    setState(() {
      if (selectedCategory == "Services") {
        filteredList = q.isEmpty
            ? List.from(services)
            : services.where((s) {
                final title = (s.title ?? '').toLowerCase();
                final name = (s.name ?? '').toLowerCase();
                return title.contains(q) || name.contains(q);
              }).toList();
      } else if (selectedCategory == "Products") {
        filteredList = q.isEmpty
            ? List.from(products)
            : products.where((p) {
                final name = (p.name ?? '').toLowerCase();
                final price = (p.price ?? '').toLowerCase();
                return name.contains(q) || price.contains(q);
              }).toList();
      } else if (selectedCategory == "Agencies") {
        filteredList = q.isEmpty
            ? List.from(agenciesList)
            : agenciesList.where((a) {
                final title = (a.title ?? '').toLowerCase();
                final location = (a.location ?? '').toLowerCase();
                return title.contains(q) || location.contains(q);
              }).toList();
      }
    });
  }

  // ----------------- CATEGORY SWITCH -----------------
  void _setCategory(String category) {
    String newCategory;

    // Map the category to standard string
    if (category == "Products" ||
        category == "Produits" ||
        category == "منتجات") {
      newCategory = "Products";
    } else if (category == "Services" || category == "خدمات") {
      newCategory = "Services";
    } else if (category == "Agencies" ||
        category == "وكالات" ||
        category == "Agences") {
      newCategory = "Agencies";
    } else {
      newCategory = "Services";
    }

    setState(() {
      selectedCategory = newCategory;
      selectedSubcategory = null;
    });

    // Refresh filteredList using current search query
    _filterSearch(_searchController.text);
  }

  // Helper method to check if button should be selected
  bool _isCategorySelected(String localizedText) {
    if (localizedText == "Services" || localizedText == "خدمات") {
      return selectedCategory == "Services";
    } else if (localizedText == "Products" ||
        localizedText == "Produits" ||
        localizedText == "منتجات") {
      return selectedCategory == "Products";
    } else if (localizedText == "Agencies" ||
        localizedText == "وكالات" ||
        localizedText == "Agences") {
      return selectedCategory == "Agencies";
    }
    return false;
  }

  // ----------------- ADD NEW AGENCY -----------------
  void addNewAgency(dynamic agency) {
    setState(() {
      agenciesList.add(agency);
      if (selectedCategory == "Agencies") {
        _filterSearch(_searchController.text);
      }
    });
  }

  // ----------------- NAVIGATION BAR -----------------
  void _onNavBarTap(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  List<Widget> get pages => [
    HomScreen(),
    _buildHomeTab(),
    LikesTab(likedItems: likedItems, username: 'Douaa Elagrari'),
    DocumentationScreen(),
    MyProfilePage(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: pages[_selectedIndex],
      bottomNavigationBar: CustomBottomNavBarPro(
        selectedIndex: _selectedIndex,
        onTap: _onNavBarTap,
      ),
    );
  }

  // ----------------- HOME TAB -----------------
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
          // CATEGORY BUTTONS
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
          // LIST OF ITEMS
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: selectedCategory == "Products"
                ? _buildProductGrid()
                : _buildListView(),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  // ----------------- LISTVIEW FOR SERVICES & AGENCIES -----------------
  Widget _buildListView() {
    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: filteredList.length,
      itemBuilder: (_, index) {
        if (selectedCategory == "Services") {
          return JobCard(professional: filteredList[index]);
        } else {
          return AgencyCard(agency: filteredList[index]);
        }
      },
    );
  }

  // ----------------- PRODUCT GRID -----------------
  Widget _buildProductGrid() {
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

  // ----------------- CATEGORY BUTTON -----------------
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
            ? Color(0xFF004E98).withOpacity(0.1)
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
