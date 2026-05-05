import 'dart:ui';
import 'package:flutter/material.dart';

class ScannedProductScreen extends StatefulWidget {
  final String barcode;
  final ProductInfo? product;
  final Function(TrackedItem) onAddItem;

  const ScannedProductScreen({
    super.key,
    required this.barcode,
    this.product,
    required this.onAddItem,
  });

  @override
  State<ScannedProductScreen> createState() => _ScannedProductScreenState();
}

class _ScannedProductScreenState extends State<ScannedProductScreen> {
  late TextEditingController nameController;
  late TextEditingController servingController;
  late TextEditingController caloriesController;
  late TextEditingController carbsController;
  late TextEditingController proteinController;
  late TextEditingController fatController;

  // Store base values per 100g for calculations
  late double baseCaloriesPer100g;
  late double baseCarbsPer100g;
  late double baseProteinPer100g;
  late double baseFatPer100g;
  late double currentServingSize;

  @override
  void initState() {
    super.initState();
    
    // Initialize base values (per 100g from API)
    baseCaloriesPer100g = widget.product?.calories ?? 0;
    baseCarbsPer100g = widget.product?.carbs ?? 0;
    baseProteinPer100g = widget.product?.protein ?? 0;
    baseFatPer100g = widget.product?.fat ?? 0;
    
    // Extract numeric value from serving size (e.g., "100g" -> 100)
    currentServingSize = _parseServingSize(widget.product?.servingSize ?? '100g');
    
    // Initialize all controllers first
    final initialName = widget.product?.name ?? 'Scanned Product';
    debugPrint('Initializing with name: $initialName');
    
    nameController = TextEditingController(text: initialName);
    servingController =
        TextEditingController(text: currentServingSize.toStringAsFixed(0));
    caloriesController = TextEditingController();
    carbsController = TextEditingController();
    proteinController = TextEditingController();
    fatController = TextEditingController();
    
    // Now calculate initial values based on serving size
    _updateNutritionValues();
    
    // Listen to serving size changes
    servingController.addListener(_onServingSizeChanged);
  }
  
  double _parseServingSize(String servingText) {
    // Extract number from text like "100g", "150 g", "1 cup" etc.
    final RegExp numberRegex = RegExp(r'(\d+\.?\d*)');
    final match = numberRegex.firstMatch(servingText);
    if (match != null) {
      return double.tryParse(match.group(1)!) ?? 100.0;
    }
    return 100.0;
  }
  
  void _onServingSizeChanged() {
    final newServing = double.tryParse(servingController.text);
    if (newServing != null && newServing > 0) {
      setState(() {
        currentServingSize = newServing;
        _updateNutritionValues();
      });
    }
  }
  
  void _updateNutritionValues() {
    // Calculate nutrition values based on serving size
    final multiplier = currentServingSize / 100.0;
    
    caloriesController.text = (baseCaloriesPer100g * multiplier).toInt().toString();
    carbsController.text = (baseCarbsPer100g * multiplier).toStringAsFixed(1);
    proteinController.text = (baseProteinPer100g * multiplier).toStringAsFixed(1);
    fatController.text = (baseFatPer100g * multiplier).toStringAsFixed(1);
  }

  @override
  void dispose() {
    servingController.removeListener(_onServingSizeChanged);
    nameController.dispose();
    servingController.dispose();
    caloriesController.dispose();
    carbsController.dispose();
    proteinController.dispose();
    fatController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hasProduct = widget.product != null;

    return Scaffold(
      backgroundColor: Color(0xFFFFFFFF),
      body: Stack(
        children: [
          // Main Content
          CustomScrollView(
            slivers: [
              // App Bar with Product Image
              SliverAppBar(
                expandedHeight: 280,
                pinned: true,
                backgroundColor: Color(0xFFF3F4F6),
                leading: IconButton(
                  icon: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.5),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.arrow_back, color: const Color(0xFF111418)),
                  ),
                  onPressed: () => Navigator.pop(context),
                ),
                flexibleSpace: FlexibleSpaceBar(
                  background: Stack(
                    fit: StackFit.expand,
                    children: [
                      // Product Image or Placeholder
                      if (widget.product?.imageUrl != null)
                        Image.network(
                          widget.product!.imageUrl!,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) {
                            return _buildImagePlaceholder();
                          },
                        )
                      else
                        _buildImagePlaceholder(),
                      // Gradient Overlay
                      Container(
                        decoration: BoxDecoration(
                          color: const Color(0xFFFAFAFA),
                        ),
                      ),
                      // Product Status Badge
                      Positioned(
                        top: 80,
                        right: 16,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFAFAFA),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                hasProduct ? Icons.check_circle : Icons.edit,
                                color: const Color(0xFF111418),
                                size: 18,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                hasProduct ? 'Found' : 'Manual Entry',
                                style: const TextStyle(
                                  color: const Color(0xFF111418),
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              // Content
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 100),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Product Title & Brand
                      if (widget.product?.brand != null &&
                          widget.product!.brand.isNotEmpty) ...[
                        Text(
                          widget.product!.brand,
                          style: TextStyle(
                            color: const Color(0xFF10B981).withOpacity(0.9),
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.5,
                          ),
                        ),
                        const SizedBox(height: 8),
                      ],
                      Text(
                        widget.product?.name ?? 'Scanned Product',
                        style: const TextStyle(
                          color: const Color(0xFF111418),
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          height: 1.2,
                        ),
                      ),
                      const SizedBox(height: 12),
                      // Barcode
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFAFAFA),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: const Color(0xFFF3F4F6),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.qr_code,
                              size: 16,
                              color: const Color(0xFF6B7079),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              widget.barcode,
                              style: TextStyle(
                                color: const Color(0xFF6B7079),
                                fontSize: 13,
                                fontFamily: 'monospace',
                                letterSpacing: 1,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (!hasProduct) ...[
                        const SizedBox(height: 16),
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: Colors.orange.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: Colors.orange.withOpacity(0.3),
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.info_outline,
                                color: Colors.orange.shade300,
                                size: 22,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  'Product not found in database. Please enter details manually.',
                                  style: TextStyle(
                                    color: Colors.orange.shade200,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: 32),
                      // Form Fields
                      _buildSectionTitle('Product Details'),
                      const SizedBox(height: 16),
                      _buildTextField(
                        controller: nameController,
                        label: 'Product Name',
                        icon: Icons.label_outline,
                        enabled: !hasProduct,
                      ),
                      const SizedBox(height: 16),
                      _buildServingSizeField(),
                      const SizedBox(height: 32),
                      _buildSectionTitle('Nutrition Facts'),
                      const SizedBox(height: 16),
                      _buildCalorieCard(),
                      const SizedBox(height: 24),
                      _buildSectionTitle('Macronutrients'),
                      const SizedBox(height: 16),
                      _buildMacrosGrid(),
                    ],
                  ),
                ),
              ),
            ],
          ),
          // Bottom Button
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: const Color(0xFFFAFAFA),
              ),
              child: SafeArea(
                top: false,
                child: ElevatedButton(
                  onPressed: _handleAddItem,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF10B981),
                    padding: const EdgeInsets.symmetric(vertical: 18),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    elevation: 8,
                    shadowColor: const Color(0xFF10B981).withOpacity(0.5),
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.add_circle_outline, size: 24),
                      SizedBox(width: 12),
                      Text(
                        'Add to Tracker',
                        style: TextStyle(
                          color: const Color(0xFF111418),
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildImagePlaceholder() {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFFAFAFA),
      ),
      child: Center(
        child: Icon(
          Icons.fastfood_rounded,
          size: 80,
          color: const Color(0xFFB0B5BC),
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: TextStyle(
        color: const Color(0xFF9AA0A6),
        fontSize: 12,
        fontWeight: FontWeight.w600,
        letterSpacing: 1.5,
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    bool enabled = true,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(enabled ? 0.08 : 0.03),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Colors.white.withOpacity(enabled ? 0.1 : 0.05),
        ),
      ),
      child: TextField(
        controller: controller,
        enabled: enabled,
        keyboardType: keyboardType,
        style: TextStyle(
          color: Colors.white.withOpacity(enabled ? 1.0 : 0.5),
          fontSize: 16,
          fontWeight: FontWeight.w500,
        ),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: TextStyle(
            color: Colors.white.withOpacity(enabled ? 0.5 : 0.3),
            fontSize: 14,
          ),
          prefixIcon: Icon(
            icon,
            color: const Color(0xFF10B981).withOpacity(enabled ? 0.7 : 0.3),
            size: 22,
          ),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 20,
            vertical: 18,
          ),
        ),
      ),
    );
  }

  Widget _buildServingSizeField() {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFFAFAFA),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFF10B981).withOpacity(0.3),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: servingController,
              keyboardType: TextInputType.number,
              style: const TextStyle(
                color: const Color(0xFF111418),
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
              decoration: InputDecoration(
                labelText: 'Serving Size',
                labelStyle: TextStyle(
                  color: const Color(0xFF6B7079),
                  fontSize: 14,
                ),
                prefixIcon: Icon(
                  Icons.scale_outlined,
                  color: const Color(0xFF10B981).withOpacity(0.8),
                  size: 22,
                ),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 18,
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Text(
              'g',
              style: TextStyle(
                color: const Color(0xFF10B981).withOpacity(0.7),
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCalorieCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFFFAFAFA),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: const Color(0xFFF59E0B).withOpacity(0.3),
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFFF59E0B), Color(0xFFD97706)],
              ),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(
              Icons.local_fire_department,
              color: const Color(0xFF111418),
              size: 32,
            ),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      'Calories',
                      style: TextStyle(
                        color: const Color(0xFF5F6470),
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (widget.product != null)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF59E0B).withOpacity(0.2),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          'auto',
                          style: TextStyle(
                            color: const Color(0xFFF59E0B).withOpacity(0.8),
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  caloriesController.text.isEmpty ? '0' : caloriesController.text,
                  style: const TextStyle(
                    color: Color(0xFFF59E0B),
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  'kcal',
                  style: TextStyle(
                    color: const Color(0xFF9AA0A6),
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMacrosGrid() {
    return Row(
      children: [
        Expanded(
          child: _buildMacroCard(
            controller: carbsController,
            label: 'Carbs',
            color: const Color(0xFFEF4444),
            icon: Icons.grain,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildMacroCard(
            controller: proteinController,
            label: 'Protein',
            color: const Color(0xFF10B981),
            icon: Icons.fitness_center,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildMacroCard(
            controller: fatController,
            label: 'Fat',
            color: const Color(0xFFA855F7),
            icon: Icons.water_drop,
          ),
        ),
      ],
    );
  }

  Widget _buildMacroCard({
    required TextEditingController controller,
    required String label,
    required Color color,
    required IconData icon,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: color.withOpacity(0.3),
        ),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withOpacity(0.2),
              shape: BoxShape.circle,
            ),
            child: Icon(
              icon,
              color: color,
              size: 20,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            label,
            style: TextStyle(
              color: const Color(0xFF5F6470),
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          if (widget.product != null) ...[
            const SizedBox(height: 2),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 4,
                vertical: 2,
              ),
              decoration: BoxDecoration(
                color: color.withOpacity(0.2),
                borderRadius: BorderRadius.circular(3),
              ),
              child: Text(
                'auto',
                style: TextStyle(
                  color: color.withOpacity(0.8),
                  fontSize: 7,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
          const SizedBox(height: 8),
          Text(
            controller.text.isEmpty ? '0.0' : controller.text,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: color,
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          Text(
            'g',
            style: TextStyle(
              color: color.withOpacity(0.5),
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }

  void _handleAddItem() {
    // Get the product name - from API or from user input
    String productName;
    if (widget.product != null) {
      // If product from API, use that name
      productName = widget.product!.name.trim();
    } else {
      // If manual entry, use controller text
      productName = nameController.text.trim();
    }
    
    // If name is empty, use a default
    if (productName.isEmpty) {
      productName = 'Food Item';
    }
    
    // Check if calories is a valid number
    final calories = int.tryParse(caloriesController.text);
    if (calories == null || calories <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: const Color(0xFF111418)),
              SizedBox(width: 12),
              Text('Please enter valid calories'),
            ],
          ),
          backgroundColor: Colors.red.shade600,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
      return;
    }

    final item = TrackedItem(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      name: productName,
      calories: int.tryParse(caloriesController.text) ?? 0,
      carbs: double.tryParse(carbsController.text) ?? 0,
      protein: double.tryParse(proteinController.text) ?? 0,
      fat: double.tryParse(fatController.text) ?? 0,
      isScanned: true,
      barcode: widget.barcode,
      servingSize: '${servingController.text}g',
      imageUrl: widget.product?.imageUrl,
    );

    widget.onAddItem(item);
    Navigator.pop(context);
  }
}

// Product Info Model
class ProductInfo {
  final String name;
  final String brand;
  final double calories;
  final double carbs;
  final double protein;
  final double fat;
  final String? imageUrl;
  final String servingSize;

  ProductInfo({
    required this.name,
    required this.brand,
    required this.calories,
    required this.carbs,
    required this.protein,
    required this.fat,
    this.imageUrl,
    required this.servingSize,
  });
}

// Tracked Item Model
class TrackedItem {
  final String id;
  final String name;
  final int calories;
  final double carbs;
  final double protein;
  final double fat;
  final bool isScanned;
  final String? barcode;
  final String? servingSize;
  final String? imageUrl;

  TrackedItem({
    required this.id,
    required this.name,
    required this.calories,
    required this.carbs,
    required this.protein,
    required this.fat,
    required this.isScanned,
    this.barcode,
    this.servingSize,
    this.imageUrl,
  });
}

